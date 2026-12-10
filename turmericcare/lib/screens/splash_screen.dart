import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import 'auth_gate.dart';
import 'onboarding_screen.dart';

/// Animated intro: the leaf logo draws itself, rings pulse, a gold scan line sweeps the leaf, then the name appears.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
  late final AnimationController _rings = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
  late final AnimationController _scan = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
    _draw.addStatusListener((s) {
      if (s == AnimationStatus.completed) _scan.repeat(reverse: true);
    });
    Future.delayed(const Duration(milliseconds: 3400), _next);
  }

  void _next() {
    if (!mounted) return;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 650),
      pageBuilder: (_, __, ___) => AppSettings.onboarded ? const AuthGate() : const OnboardingScreen(),
      transitionsBuilder: (_, a, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
        child: ScaleTransition(scale: Tween(begin: 1.04, end: 1.0).animate(a), child: child),
      ),
    ));
  }

  @override
  void dispose() {
    _draw.dispose();
    _rings.dispose();
    _scan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = 'TurmericCare';
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: kBrandGradient),
        child: Stack(children: [
          // soft glow
          Positioned(
            top: -120,
            right: -80,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(shape: BoxShape.circle, color: kTurmeric.withValues(alpha: 0.10)),
            ).animate().scale(begin: const Offset(0.6, 0.6), duration: 1600.ms, curve: Curves.easeOut),
          ),
          Positioned(
            bottom: -140,
            left: -100,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.05)),
            ).animate().scale(begin: const Offset(0.6, 0.6), duration: 1800.ms, curve: Curves.easeOut),
          ),
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 230,
                height: 230,
                child: Stack(alignment: Alignment.center, children: [
                  PulseRings(animation: _rings, size: 230),
                  AnimatedBuilder(
                    animation: Listenable.merge([_draw, _scan]),
                    builder: (_, __) => LeafLogo(
                      size: 118,
                      draw: Curves.easeInOutCubic.transform(_draw.value),
                      scan: _scan.value,
                      showScan: _draw.isCompleted,
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 8),
              // name appears letter by letter
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  title.length,
                  (i) => Text(title[i],
                          style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: 0.5))
                      .animate()
                      .fadeIn(delay: (1100 + 45 * i).ms, duration: 300.ms)
                      .slideY(begin: 0.6, end: 0, delay: (1100 + 45 * i).ms, duration: 300.ms, curve: Curves.easeOutBack),
                ),
              ),
              const SizedBox(height: 8),
              const Text('AI leaf diagnosis  •  Trusted advice', style: TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 0.3))
                  .animate()
                  .fadeIn(delay: 1800.ms, duration: 500.ms),
            ]),
          ),
          Positioned(
            left: 60,
            right: 60,
            bottom: 70,
            child: Column(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 3200),
                  curve: Curves.easeInOut,
                  builder: (_, v, __) => LinearProgressIndicator(
                    value: v,
                    minHeight: 4,
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation(kTurmeric),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text('ICAR-IISR • KAU • TNAU • DPPQS • NIPHM sources', style: TextStyle(color: Colors.white54, fontSize: 11)),
            ]).animate().fadeIn(delay: 600.ms, duration: 600.ms),
          ),
        ]),
      ),
    );
  }
}
