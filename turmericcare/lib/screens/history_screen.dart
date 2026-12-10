import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models.dart';
import '../services/history.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/scan_flow.dart';
import '../widgets/scan_tile.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _Cat {
  final String key, label;
  final Color color;
  final bool Function(AnalysisResult) test;
  const _Cat(this.key, this.label, this.color, this.test);
}

bool _ok(AnalysisResult r) => r.status == 'ok';
final _cats = <_Cat>[
  _Cat('healthy', 'Healthy', kLeafLight, (r) => _ok(r) && r.isHealthy),
  _Cat('blotch', 'Leaf blotch', kDanger, (r) => _ok(r) && r.disease == 'Blotch'),
  _Cat('spot', 'Leaf spot', const Color(0xFFB23A6B), (r) => _ok(r) && r.disease == 'Leaf_Spot'),
  _Cat('aphid', 'Aphid-like', kWarn, (r) => _ok(r) && r.disease == 'Aphids_Disease'),
  _Cat('unsure', 'Unsure / unknown', kInfo, (r) => !_ok(r)),
];

class _HistoryScreenState extends State<HistoryScreen> {
  List<ScanRecord>? _items;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    HistoryStore.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    HistoryStore.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final l = await HistoryStore.list();
    if (mounted) setState(() => _items = l);
  }

  Future<void> _delete(ScanRecord r) async {
    setState(() => _items!.remove(r));
    await HistoryStore.delete(r.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Scan deleted')));
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final shown = items == null
        ? <ScanRecord>[]
        : (_filter == 'all' ? items : items.where((s) => _cats.firstWhere((c) => c.key == _filter).test(s.result)).toList());
    return Scaffold(
      appBar: AppBar(title: const Text('Scan history')),
      body: items == null
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? Center(
                  child: EmptyState(
                    icon: Icons.history_rounded,
                    title: 'No scans saved yet',
                    text: 'Your results are saved on this phone automatically.',
                    action: FilledButton.tonalIcon(onPressed: () => startScan(context), icon: const Icon(Icons.photo_camera), label: const Text('Scan a leaf')),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 110), children: [
                    _Summary(items: items).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 40,
                      child: ListView(scrollDirection: Axis.horizontal, children: [
                        _chip('all', 'All (${items.length})', kLeaf),
                        for (final c in _cats)
                          if (items.any((s) => c.test(s.result))) _chip(c.key, c.label, c.color),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    if (shown.isEmpty)
                      const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('Nothing in this group', style: TextStyle(color: kMuted)))),
                    ...shown.asMap().entries.map((e) {
                      final rec = e.value;
                      return Dismissible(
                        key: ValueKey(rec.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          margin: const EdgeInsets.symmetric(vertical: 5),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 22),
                          decoration: BoxDecoration(color: kDanger, borderRadius: BorderRadius.circular(18)),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.delete_outline, color: Colors.white),
                            SizedBox(width: 6),
                            Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                        onDismissed: (_) => _delete(rec),
                        child: ScanTile(
                          record: rec,
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => ResultScreen(result: rec.result, image: File(rec.imagePath), fromHistory: true))),
                        ),
                      ).animate().fadeIn(delay: (40 * e.key.clamp(0, 10)).ms, duration: 300.ms);
                    }),
                    const SizedBox(height: 6),
                    const Center(child: Text('Swipe left to delete', style: TextStyle(fontSize: 12, color: kMuted))),
                  ]),
                ),
    );
  }

  Widget _chip(String key, String label, Color c) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: _filter == key,
          selectedColor: c.withValues(alpha: 0.15),
          labelStyle: TextStyle(color: _filter == key ? c : kInk, fontWeight: _filter == key ? FontWeight.w700 : FontWeight.w500),
          showCheckmark: false,
          onSelected: (_) => setState(() => _filter = key),
        ),
      );
}

/// Distribution of results as animated horizontal bars.
class _Summary extends StatelessWidget {
  final List<ScanRecord> items;
  const _Summary({required this.items});
  @override
  Widget build(BuildContext context) {
    final n = items.length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: kLine)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.insights_rounded, color: kLeaf),
          const SizedBox(width: 8),
          const Expanded(child: Text('Results overview', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
          Text('$n scan${n == 1 ? '' : 's'}', style: const TextStyle(color: kMuted)),
        ]),
        const SizedBox(height: 14),
        for (final c in _cats)
          Builder(builder: (_) {
            final k = items.where((s) => c.test(s.result)).length;
            final f = n == 0 ? 0.0 : k / n;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                SizedBox(width: 118, child: Text(c.label, style: const TextStyle(fontSize: 13))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: f),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => LinearProgressIndicator(
                        value: v,
                        minHeight: 10,
                        backgroundColor: kBg,
                        valueColor: AlwaysStoppedAnimation(c.color),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 34, child: Text('$k', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700))),
              ]),
            );
          }),
      ]),
    );
  }
}
