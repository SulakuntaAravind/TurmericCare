import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import '../screens/processing_screen.dart';
import '../screens/tap_select_screen.dart';
import '../theme.dart';

/// Photo guide + camera / gallery choice, then the analysis screen.
Future<void> startScan(BuildContext context) async {
  final src = await showModalBottomSheet<ImageSource>(context: context, isScrollControlled: true, builder: (_) => const _ScanSheet());
  if (src == null || !context.mounted) return;
  final x = await ImagePicker().pickImage(source: src, maxWidth: 1024, maxHeight: 1024, imageQuality: 85);
  if (x == null || !context.mounted) return;
  final file = File(x.path);
  final choice = await Navigator.of(context).push<TapChoice>(MaterialPageRoute(builder: (_) => TapSelectScreen(image: file)));
  if (choice == null || !context.mounted) return; // back pressed
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProcessingScreen(image: file, points: choice.points)));
}

class _ScanSheet extends StatelessWidget {
  const _ScanSheet();
  static const _tips = [
    (Icons.center_focus_strong, 'Diseased leaf in the middle', 'The app analyses the leaf at the centre of the photo.'),
    (Icons.crop_free, 'Fill the frame', 'Come close - the whole leaf should be visible.'),
    (Icons.wb_sunny_outlined, 'Good daylight', 'Avoid dark shade and strong sun glare.'),
    (Icons.back_hand_outlined, 'Hold steady', 'A sharp photo gives a more reliable result.'),
  ];
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Take a good photo', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Four quick tips for an accurate result', style: TextStyle(color: kMuted)),
          const SizedBox(height: 14),
          for (var i = 0; i < _tips.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(color: kLeaf.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                  child: Icon(_tips[i].$1, color: kLeaf, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_tips[i].$2, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(_tips[i].$3, style: const TextStyle(fontSize: 12, color: kMuted)),
                  ]),
                ),
              ]),
            ).animate().fadeIn(delay: (80 * i).ms, duration: 300.ms).slideX(begin: 0.08, end: 0),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context, ImageSource.camera),
                icon: const Icon(Icons.photo_camera_rounded),
                label: const Text('Camera'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
