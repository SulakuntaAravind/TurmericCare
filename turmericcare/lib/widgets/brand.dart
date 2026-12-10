import 'dart:math' as math;
import 'dart:ui' show PathMetric;
import 'package:flutter/material.dart';
import '../models.dart';
import '../theme.dart';

// ======================= Animated leaf logo =======================

/// Turmeric-leaf logo. [draw] 0..1 draws the outline, veins and fill; [scan] 0..1 moves a gold scan line over the leaf.
class LeafLogo extends StatelessWidget {
  final double size, draw, scan;
  final bool showScan;
  final Color color;
  const LeafLogo({super.key, this.size = 120, this.draw = 1, this.scan = 0, this.showScan = false, this.color = Colors.white});
  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size, height: size, child: CustomPaint(painter: _LeafPainter(draw, scan, showScan, color)));
}

class _LeafPainter extends CustomPainter {
  final double draw, scan;
  final bool showScan;
  final Color color;
  _LeafPainter(this.draw, this.scan, this.showScan, this.color);

  Path _leaf(double w, double h) => Path()
    ..moveTo(w * 0.5, h * 0.96)
    ..cubicTo(w * 0.10, h * 0.78, w * 0.12, h * 0.30, w * 0.50, h * 0.04)
    ..cubicTo(w * 0.88, h * 0.30, w * 0.90, h * 0.78, w * 0.50, h * 0.96)
    ..close();

  Path _partial(Path p, double t) {
    final out = Path();
    if (t <= 0) return out;
    for (final PathMetric m in p.computeMetrics()) {
      out.addPath(m.extractPath(0, m.length * t.clamp(0.0, 1.0)), Offset.zero);
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    canvas.save();
    canvas.translate(w / 2, h / 2);
    canvas.rotate(-0.42);
    canvas.translate(-w / 2, -h / 2);
    final leaf = _leaf(w, h);
    final fillT = ((draw - 0.55) / 0.45).clamp(0.0, 1.0);
    if (fillT > 0) {
      canvas.drawPath(
          leaf,
          Paint()
            ..shader = LinearGradient(
              colors: [color.withValues(alpha: 0.30 * fillT), color.withValues(alpha: 0.10 * fillT)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(Offset.zero & s));
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawPath(_partial(leaf, (draw / 0.6).clamp(0.0, 1.0)), stroke);
    // midrib + veins
    final veinT = ((draw - 0.35) / 0.5).clamp(0.0, 1.0);
    if (veinT > 0) {
      final vein = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: 0.9);
      final mid = Path()
        ..moveTo(w * 0.5, h * 1.02)
        ..lineTo(w * 0.5, h * 0.14);
      canvas.drawPath(_partial(mid, veinT), vein);
      vein.strokeWidth = w * 0.014;
      for (var i = 0; i < 5; i++) {
        final y = h * (0.78 - i * 0.12);
        final reach = w * 0.24 * (1 - math.pow((y / h - 0.5).abs() * 1.9, 2)).clamp(0.2, 1.0);
        for (final sgn in [-1.0, 1.0]) {
          final v = Path()
            ..moveTo(w * 0.5, y)
            ..quadraticBezierTo(w * 0.5 + sgn * reach * 0.5, y - h * 0.03, w * 0.5 + sgn * reach, y - h * 0.09);
          canvas.drawPath(_partial(v, ((veinT - i * 0.1) / 0.5).clamp(0.0, 1.0)), vein);
        }
      }
    }
    // scan line clipped to the leaf
    if (showScan && draw >= 1) {
      canvas.save();
      canvas.clipPath(leaf);
      final y = h * (0.05 + 0.9 * scan);
      final band = Rect.fromLTWH(0, y - h * 0.12, w, h * 0.12);
      canvas.drawRect(
          band,
          Paint()
            ..shader = LinearGradient(
              colors: [kTurmeric.withValues(alpha: 0), kTurmeric.withValues(alpha: 0.55)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(band));
      canvas.drawLine(Offset(0, y), Offset(w, y), Paint()
        ..color = kTurmeric
        ..strokeWidth = w * 0.02);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LeafPainter o) => o.draw != draw || o.scan != scan || o.showScan != showScan || o.color != color;
}

// ======================= Pulse rings =======================

/// Expanding, fading circles (driven by a repeating controller).
class PulseRings extends StatelessWidget {
  final Animation<double> animation;
  final double size;
  final Color color;
  final int rings;
  const PulseRings({super.key, required this.animation, this.size = 220, this.color = Colors.white, this.rings = 3});
  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(size: Size.square(size), painter: _RingsPainter(animation, color, rings)),
      );
}

class _RingsPainter extends CustomPainter {
  final Animation<double> anim;
  final Color color;
  final int n;
  _RingsPainter(this.anim, this.color, this.n) : super(repaint: anim); // repaints without rebuilding widgets
  @override
  void paint(Canvas canvas, Size s) {
    final t = anim.value;
    final c = s.center(Offset.zero);
    for (var i = 0; i < n; i++) {
      final p = (t + i / n) % 1.0;
      canvas.drawCircle(
          c,
          s.width * 0.18 + s.width * 0.32 * p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = color.withValues(alpha: (1 - p) * 0.35));
    }
  }

  @override
  bool shouldRepaint(_RingsPainter o) => o.anim != anim;
}

// ======================= Small building blocks =======================

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Row(children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ]),
      );
}

class StatCard extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color color;
  const StatCard({super.key, required this.icon, required this.value, required this.label, this.color = kLeaf});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: double.tryParse(value) ?? 0.0),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Text(double.tryParse(value) == null ? value : v.round().toString(),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(label, maxLines: 1, style: const TextStyle(fontSize: 12, color: kMuted)),
          ),
        ]),
      );
}

class ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const ActionTile({super.key, required this.icon, required this.label, required this.onTap, this.color = kLeaf});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, maxLines: 1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
      );
}

/// Colour, icon and short label for a scan result - used everywhere so the app is consistent.
class StatusStyle {
  final Color color;
  final IconData icon;
  final String label;
  const StatusStyle(this.color, this.icon, this.label);
  static StatusStyle of(AnalysisResult r) {
    switch (r.status) {
      case 'no_leaf_found':
        return const StatusStyle(kMuted, Icons.search_off, 'No leaf found');
      case 'unknown':
        return const StatusStyle(kWarn, Icons.help_outline, 'Unknown problem');
      case 'low_confidence':
        return const StatusStyle(kInfo, Icons.photo_camera_back_outlined, 'Unsure - retake');
      case 'uncertain_pair':
        return const StatusStyle(kInfo, Icons.compare_arrows, 'Blotch or spot?');
    }
    if (r.isHealthy) return const StatusStyle(kLeaf, Icons.eco, 'Healthy');
    if (r.disease == 'Aphids_Disease') return StatusStyle(kWarn, Icons.bug_report_outlined, diseaseName(r.disease));
    return StatusStyle(kDanger, Icons.coronavirus_outlined, diseaseName(r.disease));
  }
}

class StatusPill extends StatelessWidget {
  final StatusStyle s;
  final bool dense;
  const StatusPill(this.s, {super.key, this.dense = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
        decoration: BoxDecoration(color: s.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(30)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(s.icon, size: dense ? 13 : 15, color: s.color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(s.label,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: dense ? 11 : 12, color: s.color, fontWeight: FontWeight.w600)),
          ),
        ]),
      );
}

/// Friendly empty state with a floating icon.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, text;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, required this.text, this.action});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: kLeaf.withValues(alpha: 0.08), shape: BoxShape.circle),
            child: Icon(icon, size: 44, color: kLeaf),
          ),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: kMuted)),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ]),
      );
}
