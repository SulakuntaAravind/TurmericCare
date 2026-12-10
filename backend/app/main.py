"""TurmericCare backend — FastAPI.

GET  /health          -> model + advice status
POST /analyze         -> multipart: image (file), lang (en|ml, optional)
GET  /advice/{disease} -> advice only (used by the app's offline-first flow)
POST /ask             -> form: question  (grounded answers from the curated documents; needs GROQ_API_KEY)

Models come from NB3's deploy_bundle.zip, unzipped into MODEL_DIR (default ./models).
"""
import os, sys, time, json, threading, logging
from pathlib import Path
from fastapi import FastAPI, File, UploadFile, Form, HTTPException, Header
from fastapi.middleware.cors import CORSMiddleware

from .advice import AdviceStore

log = logging.getLogger("turmericcare"); logging.basicConfig(level=logging.INFO)
MODEL_DIR = Path(os.environ.get("MODEL_DIR", Path(__file__).resolve().parent.parent / "models"))
ADVICE_DIR = Path(os.environ.get("ADVICE_DIR", Path(__file__).resolve().parent.parent / "advice"))
MAX_BYTES = int(os.environ.get("MAX_UPLOAD_MB", "10")) * 1024 * 1024
THREADS = int(os.environ.get("TORCH_THREADS", "2"))
REQUIRE_AUTH = os.environ.get("REQUIRE_FIREBASE_AUTH", "0") == "1"
MODEL_VERSION = os.environ.get("MODEL_VERSION", "nb6")

sys.path.insert(0, str(MODEL_DIR))
from pipeline import TurmericPipeline  # noqa: E402  (shipped inside the deploy bundle)

app = FastAPI(title="TurmericCare API", version="1.0")
app.add_middleware(CORSMiddleware, allow_origins=os.environ.get("CORS_ORIGINS", "*").split(","), allow_methods=["*"], allow_headers=["*"])

t0 = time.perf_counter()
PIPE = TurmericPipeline(MODEL_DIR, threads=THREADS)
if os.environ.get("TAP_SELECT", "1") == "1":   # load MobileSAM now so the first tap is not slow (weights download once, ~40 MB)
    t_ = time.perf_counter(); PIPE._prompter(); log.info("tap-to-select model: %s (%.1fs)", "ready" if PIPE._sam else PIPE.sam_error, time.perf_counter() - t_)
LOCK = threading.Lock()          # Grad-CAM hooks keep per-call state -> one analysis at a time per instance
ADVICE = AdviceStore(ADVICE_DIR)
RAG_DIR = Path(os.environ.get("RAG_DIR", Path(__file__).resolve().parent.parent / "rag_index"))
RAG = None
if (RAG_DIR / "tc_rag.py").exists():
    try:
        sys.path.insert(0, str(RAG_DIR)); from tc_rag import TurmericRAG
        RAG = TurmericRAG(RAG_DIR)
        log.info("RAG index loaded: %d chunks; Groq key set: %s", len(RAG.ch), bool(RAG.key))
    except Exception as e:
        log.exception("RAG index failed to load: %s", e)
RAG_LOCK = threading.Lock()
log.info("models loaded in %.1fs from %s; advice rows: %d", time.perf_counter() - t0, MODEL_DIR, ADVICE.n_rows)

DISCLAIMER = ("Automatic result. The model was trained on lab photos and simulated field scenes and has not yet been validated on a large set of real field photos. "
              "Always follow the product label and consult your local agriculture officer before spraying.")

def verify_firebase(auth_header):
    if not REQUIRE_AUTH: return None
    if not auth_header or not auth_header.startswith("Bearer "): raise HTTPException(401, "missing Firebase ID token")
    try:
        import firebase_admin
        from firebase_admin import auth as fb_auth
        if not firebase_admin._apps: firebase_admin.initialize_app()
        return fb_auth.verify_id_token(auth_header.split(" ", 1)[1])["uid"]
    except Exception as e:
        raise HTTPException(401, f"invalid token: {type(e).__name__}")

@app.get("/health")
def health():
    return dict(status="ok", model_version=MODEL_VERSION, classifier=f'{PIPE.cfg["arch"]} ({PIPE.family})', classes=PIPE.cfg["classes"], advice_rows=ADVICE.n_rows,
                advice_sources=ADVICE.n_sources, rag_chunks=len(RAG.ch) if RAG else 0, rag_llm=bool(RAG and RAG.key), thresholds=dict(tau=PIPE.cfg["tau"], pair_max_conf=PIPE.cfg["pair_max_conf"], ood=(PIPE.cfg.get("ood") or {}).get("threshold")),
                tap_select=dict(loaded=bool(PIPE._sam), error=PIPE.sam_error))

@app.post("/ask")
def ask(question: str = Form(...), authorization: str | None = Header(None)):
    verify_firebase(authorization)
    q = question.strip()
    if not 3 <= len(q) <= 400: raise HTTPException(400, "question must be 3-400 characters")
    if RAG is None: return dict(status="unavailable", message="Question answering is not available on this server.", items=[])
    t = time.perf_counter()
    try:
        with RAG_LOCK: res = RAG.ask(q)
    except Exception as e:
        log.exception("ask failed"); return dict(status="error", message="The answer service is busy. Please try again.", items=[])
    res["latency_ms"] = round((time.perf_counter() - t) * 1000); res["question"] = q
    return res

@app.get("/advice/{disease}")
def advice(disease: str, severity_percent: float | None = None):
    if disease not in PIPE.cfg["classes"]: raise HTTPException(404, "unknown disease")
    return ADVICE.lookup(disease, severity_percent)

@app.post("/analyze")
def analyze(image: UploadFile = File(...), lang: str = Form("en"), images: bool = Form(True),
            points: str | None = Form(None), box: str | None = Form(None),
            authorization: str | None = Header(None)):
    """points: JSON [[x, y], ...] and box: JSON [x0, y0, x1, y1], as fractions 0-1 of the photo (tap-to-select)."""
    uid = verify_firebase(authorization)
    prompt = {}
    try:
        if points:
            pts = json.loads(points)
            if not (isinstance(pts, list) and 1 <= len(pts) <= 5 and all(len(p) == 2 and all(0 <= float(v) <= 1 for v in p) for p in pts)): raise ValueError
            prompt["points"] = [[float(p[0]), float(p[1])] for p in pts]
        if box:
            b = [float(v) for v in json.loads(box)]
            if len(b) != 4 or not all(0 <= v <= 1 for v in b) or b[2] <= b[0] or b[3] <= b[1]: raise ValueError
            prompt["box"] = b
    except (ValueError, TypeError):
        raise HTTPException(400, "points/box must be fractions between 0 and 1")
    data = image.file.read(MAX_BYTES + 1)
    if not data: raise HTTPException(400, "empty upload")
    if len(data) > MAX_BYTES: raise HTTPException(413, f"image larger than {MAX_BYTES // (1024 * 1024)} MB")
    t = time.perf_counter()
    try:
        with LOCK: res = PIPE.analyze(data, want_images=images, prompt=prompt or None)
    except Exception as e:
        log.exception("analysis failed"); raise HTTPException(422, f"could not read or analyse the image: {type(e).__name__}")
    res["model_version"] = MODEL_VERSION; res["lang"] = lang; res["disclaimer"] = DISCLAIMER
    if res["status"] == "ok" and res["disease"] != "Healthy_Leaf":
        sev = res["severity"]
        if res["disease"] == "Aphids_Disease":
            # area % of tiny feeding scars disagreed with manual annotation (r = 0.53, n = 10) -> report the scar count, no area grade
            sev.update(measure="scar_count", area_validated=False,
                       note="Aphid damage is shown as a count of feeding scars. Area and grade are not used because tiny scars "
                            "cannot be measured reliably as leaf area.")
            res["management"] = ADVICE.lookup(res["disease"], None)
        else:
            sev.update(measure="area", area_validated=True,
                       note="Damaged leaf area. Checked against manual annotation on 20 Blotch / Leaf Spot leaves "
                            "(average error about 3 percentage points).")
            res["management"] = ADVICE.lookup(res["disease"], sev["percent"])
    elif res["status"] == "ok":
        res["management"] = dict(status="not_needed", message="No disease detected. Keep monitoring the crop.")
    elif res["status"] == "unknown":
        res["management"] = dict(status="withheld", message="This leaf does not look like any of the problems the model knows "
                                 "(leaf blotch, leaf spot, aphid-like damage). It may be a different disease, a nutrient problem or sun scorch. "
                                 "Please show the plant to your local agriculture officer.")
    else:
        res["management"] = dict(status="withheld", message="Advice is shown only for confident results. Please retake the photo.")
    res.setdefault("timings", {})["server_total_ms"] = round((time.perf_counter() - t) * 1000, 1)
    log.info("analyze uid=%s seg=%s status=%s disease=%s conf=%.3f ood=%s ms=%.0f", uid, res.get("segmentation"), res["status"], res.get("disease"),
             res.get("confidence") or 0, (res.get("ood") or {}).get("distance"), res["timings"]["server_total_ms"])
    return res
