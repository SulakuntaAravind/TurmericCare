"""Tap-to-select leaf segmentation with a promptable foundation model (MobileSAM via ultralytics).

The user taps the diseased leaf; the tap point(s) prompt the model, which returns the mask of exactly that leaf,
even among soil, weeds and neighbouring turmeric leaves. Used only when the app sends a tap; otherwise the
trained LR-ASPP segmenter (automatic mode) is used.
"""
import os
import numpy as np, cv2


class LeafPrompter:
    def __init__(self, weights="mobile_sam.pt", weights_dir=None):
        from ultralytics import SAM          # pip install ultralytics  (weights download automatically on first use)
        path = os.path.join(weights_dir, weights) if weights_dir and os.path.exists(os.path.join(weights_dir, weights)) else weights
        self.model = SAM(path)
        self.name = weights

    @staticmethod
    def _clean(m, pts):
        """Keep the connected region that contains the tap(s); fill small holes."""
        m = (m > 0).astype(np.uint8)
        n, lbl, st, _ = cv2.connectedComponentsWithStats(m, 8)
        if n > 2:
            keep = {lbl[int(y), int(x)] for x, y in pts if 0 <= int(y) < m.shape[0] and 0 <= int(x) < m.shape[1]} - {0}
            if not keep: keep = {1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))}
            m = np.isin(lbl, list(keep)).astype(np.uint8)
        k = max(3, int(round(min(m.shape) * 0.006)) | 1)
        m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((k, k), np.uint8))
        pad = np.pad(m, 1); ff = pad.copy()
        cv2.floodFill(ff, np.zeros((ff.shape[0] + 2, ff.shape[1] + 2), np.uint8), (0, 0), 1)
        return (pad | (ff == 0)).astype(np.uint8)[1:-1, 1:-1]

    def mask(self, rgb, points=None, box=None):
        """rgb: HxWx3 uint8. points: [[x, y], ...] in pixels (all on the same leaf). box: [x0, y0, x1, y1] in pixels."""
        H, W = rgb.shape[:2]; kw = {}
        if points:
            kw.update(points=[[[float(x), float(y)] for x, y in points]], labels=[[1] * len(points)])   # one object, several positive taps
        if box:
            kw.update(bboxes=[[float(v) for v in box]])
        if not kw: return None
        r = self.model.predict(np.ascontiguousarray(rgb[..., ::-1]), verbose=False, **kw)[0]
        if r.masks is None or len(r.masks.data) == 0: return None
        ms = r.masks.data.cpu().numpy() > 0.5
        if ms.shape[1:] != (H, W):
            ms = np.stack([cv2.resize(x.astype(np.uint8), (W, H), interpolation=cv2.INTER_NEAREST) > 0 for x in ms])
        pts = points or [((box[0] + box[2]) / 2, (box[1] + box[3]) / 2)]
        hits = [sum(x[int(min(H - 1, max(0, py))), int(min(W - 1, max(0, px)))] for px, py in pts) for x in ms]
        m = ms[int(np.argmax([h * 1e6 + x.sum() for h, x in zip(hits, ms)]))]
        return self._clean(m, pts)
