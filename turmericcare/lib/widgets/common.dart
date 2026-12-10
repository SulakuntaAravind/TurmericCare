import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';

/// Animated circular confidence ring (counts up on first build).
class ConfidenceRing extends StatelessWidget {
  final double value; // 0..1
  final double size;
  const ConfidenceRing({super.key, required this.value, this.size = 96});

  @override
  Widget build(BuildContext context) {
    final color = value >= 0.85 ? kLeaf : (value >= 0.6 ? kWarn : kDanger);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: v,
              strokeWidth: 9,
              backgroundColor: color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(color),
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${(v * 100).round()}%', style: TextStyle(fontSize: size * 0.24, fontWeight: FontWeight.w700)),
            Text('confidence', style: TextStyle(fontSize: size * 0.1, color: Colors.black54)),
          ]),
        ]),
      ),
    );
  }
}

/// Half-circle gauge for the damaged-area percentage.
class SeverityGauge extends StatelessWidget {
  final double percent; // 0..100
  const SeverityGauge({super.key, required this.percent});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: percent.clamp(0, 100)),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => SizedBox(
        width: 170,
        height: 100,
        child: CustomPaint(
          painter: _GaugePainter(v / 100),
          child: Align(
            alignment: const Alignment(0, 0.9),
            child: Text('${v.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double f;
  _GaugePainter(this.f);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(10, 10, size.width - 20, (size.width - 20));
    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..color = Colors.black12;
    canvas.drawArc(rect, math.pi, math.pi, false, bg);
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        startAngle: math.pi,
        endAngle: 2 * math.pi,
        colors: [kLeaf, kTurmeric, kDanger],
      ).createShader(rect);
    canvas.drawArc(rect, math.pi, math.pi * f.clamp(0.0, 1.0), false, fg);
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.f != f;
}

/// Chip showing the CIB&RC label-claim status of a product.
class LabelChip extends StatelessWidget {
  final String claim; // yes | no | unknown | ''
  const LabelChip(this.claim, {super.key});
  @override
  Widget build(BuildContext context) {
    late final String text;
    late final Color c;
    late final IconData icon;
    switch (claim) {
      case 'yes':
        text = 'Label claim for turmeric (CIB&RC)';
        c = kLeaf;
        icon = Icons.verified;
        break;
      case 'no':
        text = 'No turmeric label claim (CIB&RC)';
        c = kWarn;
        icon = Icons.info_outline;
        break;
      case 'unknown':
        text = 'Not in CIB&RC lists checked';
        c = Colors.blueGrey;
        icon = Icons.help_outline;
        break;
      default:
        return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: c),
        const SizedBox(width: 5),
        Flexible(child: Text(text, style: TextStyle(fontSize: 12, color: c, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

class SourceLine extends StatelessWidget {
  final String title;
  final String page;
  const SourceLine(this.title, this.page, {super.key});
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.menu_book_outlined, size: 15, color: Colors.black45),
        const SizedBox(width: 6),
        Expanded(
          child: Text('$title${page.isEmpty ? '' : ' - p. $page'}',
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ),
      ]);
}

/// Coloured banner for warnings and notes.
class Banner2 extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Color color;
  const Banner2({super.key, required this.icon, required this.title, required this.text, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
              const SizedBox(height: 2),
              Text(text, style: const TextStyle(fontSize: 13)),
            ]),
          ),
        ]),
      );
}

class DemoBadge extends StatelessWidget {
  const DemoBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: kTurmeric, borderRadius: BorderRadius.circular(8)),
        child: const Text('DEMO', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
      );
}
