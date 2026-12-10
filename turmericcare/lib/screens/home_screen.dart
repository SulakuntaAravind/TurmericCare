import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/auth.dart';
import '../services/history.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import '../widgets/scan_flow.dart';
import '../widgets/scan_tile.dart';
import 'ask_screen.dart';
import 'result_screen.dart';
import 'settings_screen.dart';

export '../widgets/scan_tile.dart' show ScanTile;

class HomeScreen extends StatefulWidget {
  final void Function(int tab)? onTab;
  const HomeScreen({super.key, this.onTab});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  List<ScanRecord> _all = [];
  late final AnimationController _rings = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();

  @override
  void initState() {
    super.initState();
    HistoryStore.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    HistoryStore.changes.removeListener(_load);
    _rings.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final all = await HistoryStore.list();
    if (mounted) setState(() => _all = all);
  }

  void _open(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
  }

  @override
  Widget build(BuildContext context) {
    final name = (AuthService.user?.displayName ?? '').trim();
    final first = name.isEmpty ? (AuthService.isGuest ? 'Guest' : 'Farmer') : name.split(' ').first;
    final healthy = _all.where((r) => r.result.status == 'ok' && r.result.isHealthy).length;
    final problems = _all.where((r) => r.result.status == 'ok' && !r.result.isHealthy).length;
    final unsure = _all.length - healthy - problems;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 110), children: [
            // ---------- header ----------
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$_greeting,', style: const TextStyle(color: kMuted, fontSize: 14)),
                  Text(first, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                ]),
              ),
              if (AppSettings.demoMode) const Padding(padding: EdgeInsets.only(right: 8), child: DemoBadge()),
              IconButton.filledTonal(onPressed: () => _open(const SettingsScreen()), icon: const Icon(Icons.tune_rounded)),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => widget.onTab?.call(3),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: kLeaf,
                  child: Text(first.characters.first.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
              ),
            ]).animate().fadeIn(duration: 400.ms),
            const SizedBox(height: 18),
            // ---------- hero scan card ----------
            _HeroCard(rings: _rings, onScan: () => startScan(context))
                .animate()
                .fadeIn(delay: 100.ms, duration: 500.ms)
                .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
            // ---------- stats ----------
            const SectionHeader('Your field at a glance'),
            Row(children: [
              Expanded(child: StatCard(icon: Icons.document_scanner_outlined, value: '${_all.length}', label: 'Scans')),
              const SizedBox(width: 10),
              Expanded(child: StatCard(icon: Icons.eco_outlined, value: '$healthy', label: 'Healthy', color: kLeafLight)),
              const SizedBox(width: 10),
              Expanded(child: StatCard(icon: Icons.coronavirus_outlined, value: '$problems', label: 'Problems', color: kDanger)),
              const SizedBox(width: 10),
              Expanded(child: StatCard(icon: Icons.help_outline, value: '$unsure', label: 'Unsure', color: kInfo)),
            ]).animate().fadeIn(delay: 200.ms, duration: 400.ms),
            // ---------- quick actions ----------
            const SectionHeader('Quick actions'),
            Row(
              children: [
                ActionTile(icon: Icons.question_answer_outlined, label: 'Ask', color: kInfo, onTap: () => _open(const AskScreen())),
                ActionTile(icon: Icons.local_library_outlined, label: 'Library', onTap: () => widget.onTab?.call(2)),
                ActionTile(icon: Icons.history_rounded, label: 'History', color: kTurmeric, onTap: () => widget.onTab?.call(1)),
                ActionTile(icon: Icons.photo_library_outlined, label: 'Gallery', color: kWarn, onTap: () => startScan(context)),
              ]
                  .asMap()
                  .entries
                  .expand((e) => [
                        if (e.key > 0) const SizedBox(width: 10),
                        Expanded(child: e.value.animate().fadeIn(delay: (250 + 60 * e.key).ms).scale(begin: const Offset(0.9, 0.9))),
                      ])
                  .toList(),
            ),
            // ---------- tips ----------
            const SectionHeader('Field tips'),
            const _TipsCarousel(),
            // ---------- recent ----------
            SectionHeader('Recent scans', action: _all.isEmpty ? null : 'See all', onAction: () => widget.onTab?.call(1)),
            if (_all.isEmpty)
              EmptyState(
                icon: Icons.eco_outlined,
                title: 'No scans yet',
                text: 'Tap the gold button to check your first turmeric leaf.',
                action: FilledButton.tonalIcon(onPressed: () => startScan(context), icon: const Icon(Icons.photo_camera), label: const Text('Scan a leaf')),
              ),
            ..._all.take(3).toList().asMap().entries.map((e) => ScanTile(
                  record: e.value,
                  onTap: () => _open(ResultScreen(result: e.value.result, image: File(e.value.imagePath), fromHistory: true)),
                ).animate().fadeIn(delay: (300 + 80 * e.key).ms, duration: 350.ms).slideX(begin: 0.06, end: 0)),
          ]),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final Animation<double> rings;
  final VoidCallback onScan;
  const _HeroCard({required this.rings, required this.onScan});
  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(gradient: kBrandGradient, borderRadius: BorderRadius.circular(26), boxShadow: softShadow(kLeaf)),
      child: Stack(children: [
        Positioned(right: -60, top: -50, child: PulseRings(animation: rings, size: 240, color: Colors.white)),
        const Positioned(right: 18, top: 26, child: RepaintBoundary(child: LeafLogo(size: 84, draw: 1))),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
              child: const Text('AI leaf check', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 12),
            const SizedBox(
              width: 200,
              child: Text('Is your turmeric healthy?', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w700, height: 1.2)),
            ),
            const SizedBox(height: 6),
            const SizedBox(
              width: 200,
              child: Text('Leaf blotch, leaf spot or aphid-like damage - with trusted advice.',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: kTurmeric,
                foregroundColor: kInk,
                minimumSize: const Size(180, 50),
              ),
              onPressed: onScan,
              icon: const Icon(Icons.photo_camera_rounded),
              label: const Text('Scan a leaf'),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _TipsCarousel extends StatefulWidget {
  const _TipsCarousel();
  @override
  State<_TipsCarousel> createState() => _TipsCarouselState();
}

class _TipsCarouselState extends State<_TipsCarousel> {
  final _pc = PageController(viewportFraction: 0.88);
  int _p = 0;
  Timer? _t;
  static const _tips = [
    (Icons.water_drop_outlined, kInfo, 'Avoid water logging', 'Raised beds and good drainage reduce leaf spot and rhizome rot.'),
    (Icons.cleaning_services_outlined, kLeaf, 'Field sanitation', 'Remove and destroy badly infected leaves to cut the source of infection.'),
    (Icons.event_repeat_outlined, kTurmeric, 'Rotate crops', 'Rotate turmeric with cereals or legumes to reduce disease build-up.'),
    (Icons.health_and_safety_outlined, kDanger, 'Spray safely', 'Wear gloves and a mask. Follow the label and the waiting period before harvest.'),
  ];

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_pc.hasClients) return;
      _pc.animateToPage((_p + 1) % _tips.length, duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      SizedBox(
        height: 112,
        child: PageView.builder(
          controller: _pc,
          padEnds: false,
          itemCount: _tips.length,
          onPageChanged: (i) => setState(() => _p = i),
          itemBuilder: (_, i) {
            final t = _tips[i];
            return Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: kLine),
                ),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: t.$2.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                    child: Icon(t.$1, color: t.$2),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t.$3, style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(t.$4, style: const TextStyle(fontSize: 12, color: kMuted), maxLines: 3, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 8),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          _tips.length,
          (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: _p == i ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(color: _p == i ? kLeaf : kLine, borderRadius: BorderRadius.circular(3)),
          ),
        ),
      ),
    ]);
  }
}
