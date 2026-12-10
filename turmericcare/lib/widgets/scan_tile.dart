import 'dart:io';
import 'package:flutter/material.dart';
import '../services/history.dart';
import '../theme.dart';
import 'brand.dart';
import 'common.dart';

String friendlyTime(DateTime t) {
  final now = DateTime.now();
  final d = now.difference(t);
  final hm = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (t.day == now.day && t.month == now.month && t.year == now.year) return 'Today, $hm';
  final y = now.subtract(const Duration(days: 1));
  if (t.day == y.day && t.month == y.month && t.year == y.year) return 'Yesterday, $hm';
  return '${t.day}/${t.month}/${t.year}, $hm';
}

class ScanTile extends StatelessWidget {
  final ScanRecord record;
  final VoidCallback onTap;
  const ScanTile({super.key, required this.record, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final r = record.result;
    final st = StatusStyle.of(r);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(record.imagePath), width: 62, height: 62, fit: BoxFit.cover, cacheWidth: 186,
                    errorBuilder: (_, __, ___) => Container(width: 62, height: 62, color: kBg, child: const Icon(Icons.image_not_supported))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: StatusPill(st, dense: true)),
                    if (r.demo) ...[const SizedBox(width: 6), const DemoBadge()],
                  ]),
                  const SizedBox(height: 6),
                  Text(
                    r.status == 'ok' && !r.isHealthy
                        ? '${(r.confidence * 100).round()}% sure  •  ${r.severity.isCount ? '${r.severity.lesionCount} scars' : 'damage ${r.severity.percent.toStringAsFixed(1)}%'}'
                        : (r.status == 'ok' ? '${(r.confidence * 100).round()}% sure' : 'No diagnosis given'),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(friendlyTime(record.time), style: const TextStyle(fontSize: 12, color: kMuted)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: kMuted),
            ]),
          ),
        ),
      ),
    );
  }
}
