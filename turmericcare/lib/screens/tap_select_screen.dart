import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme.dart';

/// Result of the tap screen: the tapped points as fractions (0-1) of the photo, or empty for automatic mode.
class TapChoice {
  final List<Offset> points;
  const TapChoice(this.points);
  bool get auto => points.isEmpty;
}

/// "Tap the diseased leaf": the user marks the leaf to analyse, so neighbours, weeds and soil are ignored.
class TapSelectScreen extends StatefulWidget {
  final File image;
  const TapSelectScreen({super.key, required this.image});
  @override
  State<TapSelectScreen> createState() => _TapSelectScreenState();
}

class _TapSelectScreenState extends State<TapSelectScreen> {
  double? _ar; // width / height of the photo as displayed
  final _pts = <Offset>[]; // fractions 0-1
  static const _max = 3;

  @override
  void initState() {
    super.initState();
    _size();
  }

  Future<void> _size() async {
    final img = await decodeImageFromList(await widget.image.readAsBytes());
    if (mounted) setState(() => _ar = img.width / img.height);
    img.dispose();
  }

  void _tap(Offset local, Size size) {
    final f = Offset((local.dx / size.width).clamp(0.0, 1.0), (local.dy / size.height).clamp(0.0, 1.0));
    setState(() {
      if (_pts.length >= _max) _pts.removeAt(0);
      _pts.add(f);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kForest,
      appBar: AppBar(
        backgroundColor: kForest,
        foregroundColor: Colors.white,
        title: const Text('Select the leaf', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(children: [
              const Icon(Icons.touch_app_rounded, color: kTurmeric),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _pts.isEmpty
                      ? 'Tap on the diseased leaf. The app will analyse only that leaf.'
                      : 'Good. Tap again on the same leaf to add a point (up to $_max), or press Analyse.',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ]),
          ).animate().fadeIn(duration: 300.ms),
          Expanded(
            child: Center(
              child: _ar == null
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: AspectRatio(
                        aspectRatio: _ar!,
                        child: LayoutBuilder(
                          builder: (_, c) => GestureDetector(
                            onTapDown: (d) => _tap(d.localPosition, Size(c.maxWidth, c.maxHeight)),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Stack(fit: StackFit.expand, children: [
                                Image.file(widget.image, fit: BoxFit.fill),
                                for (var i = 0; i < _pts.length; i++)
                                  Positioned(
                                    left: _pts[i].dx * c.maxWidth - 22,
                                    top: _pts[i].dy * c.maxHeight - 22,
                                    child: _Marker(index: i + 1, key: ValueKey('${_pts[i].dx}-${_pts[i].dy}')),
                                  ),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: kTurmeric, foregroundColor: kInk, disabledBackgroundColor: Colors.white24),
                onPressed: _pts.isEmpty ? null : () => Navigator.pop(context, TapChoice(List.of(_pts))),
                icon: const Icon(Icons.biotech_rounded),
                label: const Text('Analyse this leaf'),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.white70),
                    onPressed: _pts.isEmpty ? null : () => setState(_pts.clear),
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Clear taps'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: () => Navigator.pop(context, const TapChoice([])),
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Find it for me'),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Marker extends StatelessWidget {
  final int index;
  const _Marker({super.key, required this.index});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 44,
        height: 44,
        child: Stack(alignment: Alignment.center, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: kTurmeric, width: 3)),
          ).animate(onPlay: (c) => c.repeat()).scaleXY(begin: 0.6, end: 1.2, duration: 1100.ms).fadeOut(duration: 1100.ms),
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kTurmeric,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)],
            ),
            child: Text('$index', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: kInk)),
          ).animate().scale(begin: const Offset(0.2, 0.2), duration: 300.ms, curve: Curves.easeOutBack),
        ]),
      );
}
