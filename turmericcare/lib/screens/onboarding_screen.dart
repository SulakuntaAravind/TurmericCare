import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/settings.dart';
import '../theme.dart';
import 'auth_gate.dart';

class _Page {
  final IconData icon;
  final List<IconData> satellites;
  final Color accent;
  final String title, text;
  const _Page(this.icon, this.satellites, this.accent, this.title, this.text);
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _page = 0;

  static const _pages = [
    _Page(Icons.photo_camera_rounded, [Icons.wb_sunny_outlined, Icons.crop_free, Icons.eco_outlined], kLeaf, 'Photograph one leaf',
        'Put the diseased leaf in the middle of the photo, fill the frame and use daylight. Avoid blur and harsh shadows.'),
    _Page(Icons.biotech_rounded, [Icons.auto_awesome, Icons.blur_on, Icons.insights], kTurmeric, 'Instant AI diagnosis',
        'The app cuts out the leaf, recognises leaf blotch, leaf spot or aphid-like damage, shows where it looked and how much of the leaf is damaged.'),
    _Page(Icons.verified_user_rounded, [Icons.menu_book_outlined, Icons.science_outlined, Icons.gpp_good_outlined], kInfo,
        'Advice you can trust',
        'Every recommendation is quoted from ICAR-IISR, KAU, TNAU, DPPQS or NIPHM with the page number. Unsure results are never forced into a diagnosis.'),
  ];

  Future<void> _done() async {
    await AppSettings.setOnboarded();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AuthGate()));
  }

  @override
  Widget build(BuildContext context) {
    final p = _pages[_page];
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [p.accent.withValues(alpha: 0.14), kBg],
            begin: Alignment.topCenter,
            end: Alignment.center,
          ),
        ),
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(children: [
                Text('${_page + 1} / ${_pages.length}', style: const TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
                const Spacer(),
                TextButton(onPressed: _done, child: const Text('Skip')),
              ]),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _OnboardPage(page: _pages[i], key: ValueKey(i)),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.all(4),
                  width: _page == i ? 28 : 8,
                  height: 8,
                  decoration: BoxDecoration(color: _page == i ? p.accent : kLine, borderRadius: BorderRadius.circular(4)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: p.accent == kTurmeric ? kLeaf : p.accent),
                onPressed: () => _page == _pages.length - 1
                    ? _done()
                    : _pc.nextPage(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(_page == _pages.length - 1 ? 'Get started' : 'Next'),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 20),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _OnboardPage extends StatelessWidget {
  final _Page page;
  const _OnboardPage({super.key, required this.page});
  @override
  Widget build(BuildContext context) {
    final a = page.accent;
    const offsets = [Offset(-92, -70), Offset(96, -30), Offset(-70, 88)];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        SizedBox(
          width: 280,
          height: 260,
          child: Stack(alignment: Alignment.center, children: [
            Container(width: 220, height: 220, decoration: BoxDecoration(shape: BoxShape.circle, color: a.withValues(alpha: 0.08)))
                .animate()
                .scale(begin: const Offset(0.5, 0.5), duration: 600.ms, curve: Curves.easeOutBack),
            Container(width: 160, height: 160, decoration: BoxDecoration(shape: BoxShape.circle, color: a.withValues(alpha: 0.14)))
                .animate()
                .scale(begin: const Offset(0.5, 0.5), delay: 100.ms, duration: 600.ms, curve: Curves.easeOutBack),
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: a,
                boxShadow: [BoxShadow(color: a.withValues(alpha: 0.4), blurRadius: 30, offset: const Offset(0, 12))],
              ),
              child: Icon(page.icon, color: Colors.white, size: 50),
            ).animate().scale(begin: const Offset(0.3, 0.3), delay: 200.ms, duration: 650.ms, curve: Curves.elasticOut),
            for (var k = 0; k < 3; k++)
              Transform.translate(
                offset: offsets[k],
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: softShadow()),
                  child: Icon(page.satellites[k], color: a, size: 22),
                )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .moveY(begin: -5, end: 5, duration: (1600 + 300 * k).ms, curve: Curves.easeInOut)
                    .animate()
                    .fadeIn(delay: (400 + 120 * k).ms)
                    .scale(begin: const Offset(0.4, 0.4), delay: (400 + 120 * k).ms, curve: Curves.easeOutBack),
              ),
          ]),
        ),
        const SizedBox(height: 30),
        Text(page.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))
            .animate()
            .fadeIn(delay: 250.ms, duration: 450.ms)
            .slideY(begin: 0.3, end: 0),
        const SizedBox(height: 12),
        Text(page.text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: kMuted, height: 1.5))
            .animate()
            .fadeIn(delay: 380.ms, duration: 450.ms),
      ]),
    );
  }
}
