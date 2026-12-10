import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/api.dart';
import '../services/cloud.dart';
import '../services/history.dart';
import '../theme.dart';
import 'result_screen.dart';

/// Shows the photo with a scanning-line animation while the server analyses it.
class ProcessingScreen extends StatefulWidget {
  final File image;
  final List<Offset> points; // tapped leaf points (fractions 0-1); empty = automatic leaf finding
  const ProcessingScreen({super.key, required this.image, this.points = const []});
  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _scan =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
  static const _stages = ['Finding the leaf', 'Identifying the disease', 'Locating damaged areas', 'Looking up trusted advice'];
  int _stage = 0;
  Timer? _timer;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 1400), (t) {
      if (_stage < _stages.length - 1) setState(() => _stage++);
    });
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _error = null;
      _stage = 0;
    });
    try {
      final res = await Api.analyze(widget.image, points: widget.points);
      final rec = await HistoryStore.save(widget.image, res);
      CloudStore.logScan(rec.id, res); // not awaited: never blocks the result
      _timer?.cancel();
      if (!mounted) return;
      setState(() => _stage = _stages.length);
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => ResultScreen(result: res, image: File(rec.imagePath), heroTag: 'processing'),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ));
    } on ApiException catch (e) {
      _timer?.cancel();
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    _scan.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analysing')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(fit: StackFit.expand, children: [
                Hero(tag: 'processing', child: Image.file(widget.image, fit: BoxFit.cover)),
                if (_error == null) Container(color: kForest.withValues(alpha: 0.18)),
                if (_error == null) const _Viewfinder(),
                if (_error == null)
                  AnimatedBuilder(
                    animation: _scan,
                    builder: (_, __) => Align(
                      alignment: Alignment(0, -1 + 2 * _scan.value),
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(boxShadow: [
                          BoxShadow(color: kTurmeric.withValues(alpha: 0.9), blurRadius: 18, spreadRadius: 4),
                        ], color: kTurmeric),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 18),
          if (_error == null) ...[
            Row(children: [
              const Expanded(child: Text('Analysing your leaf', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: (_stage + 1) / (_stages.length + 1)),
                duration: const Duration(milliseconds: 700),
                builder: (_, v, __) => Text('${(v * 100).round()}%', style: const TextStyle(color: kLeaf, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: (_stage + 1) / (_stages.length + 1)),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOut,
                builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: kLine, valueColor: const AlwaysStoppedAnimation(kLeaf)),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (_error == null)
            ...List.generate(_stages.length, (i) {
              final done = i < _stage;
              final active = i == _stage;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: done
                        ? const Icon(Icons.check_circle, color: kLeaf, key: ValueKey('d'))
                        : active
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                            : const Icon(Icons.radio_button_unchecked, color: Colors.black26, key: ValueKey('p')),
                  ),
                  const SizedBox(width: 12),
                  Text(_stages[i], style: TextStyle(fontSize: 16, color: done || active ? Colors.black87 : Colors.black38)),
                ]),
              ).animate().fadeIn(delay: (100 * i).ms);
            })
          else
            _ErrorView(error: _error!, onRetry: _run),
        ]),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final ApiException error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});
  @override
  Widget build(BuildContext context) {
    final icon = switch (error.kind) {
      'offline' => Icons.wifi_off,
      'timeout' => Icons.timer_off_outlined,
      'bad_image' => Icons.broken_image_outlined,
      _ => Icons.error_outline,
    };
    final title = switch (error.kind) {
      'offline' => 'No connection',
      'timeout' => 'Taking too long',
      'bad_image' => 'Photo problem',
      _ => 'Something went wrong',
    };
    return Column(children: [
      Icon(icon, size: 48, color: kDanger),
      const SizedBox(height: 8),
      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(error.message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
      const SizedBox(height: 16),
      FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Try again')),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Back')),
    ]).animate().fadeIn().shake(hz: 3, duration: 400.ms);
  }
}


/// Camera-style corner brackets with a gentle pulse.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder();
  @override
  Widget build(BuildContext context) {
    Widget corner(Alignment a) {
      final top = a.y < 0, left = a.x < 0;
      return Align(
        alignment: a,
        child: Container(
          width: 42,
          height: 42,
          margin: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            border: Border(
              top: top ? const BorderSide(color: Colors.white, width: 4) : BorderSide.none,
              bottom: !top ? const BorderSide(color: Colors.white, width: 4) : BorderSide.none,
              left: left ? const BorderSide(color: Colors.white, width: 4) : BorderSide.none,
              right: !left ? const BorderSide(color: Colors.white, width: 4) : BorderSide.none,
            ),
          ),
        ),
      );
    }
    return Stack(children: [
      corner(Alignment.topLeft),
      corner(Alignment.topRight),
      corner(Alignment.bottomLeft),
      corner(Alignment.bottomRight),
    ]).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(begin: 1, end: 0.96, duration: 1200.ms, curve: Curves.easeInOut);
  }
}
