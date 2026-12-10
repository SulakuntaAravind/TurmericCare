import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models.dart';

class ScanRecord {
  final String id;
  final DateTime time;
  final String imagePath;
  final AnalysisResult result;
  ScanRecord(this.id, this.time, this.imagePath, this.result);
}

/// Stores each scan as <id>.json + <id>.jpg in the app's documents folder (stays on the phone).
class HistoryStore {
  /// Bumped whenever scans are added or removed, so open screens can refresh.
  static final changes = ValueNotifier<int>(0);

  static Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/scans');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  static Future<ScanRecord> save(File image, AnalysisResult result) async {
    final d = await _dir();
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final img = await image.copy('${d.path}/$id.jpg');
    final rec = {'id': id, 'time': DateTime.now().toIso8601String(), 'image': img.path, 'result': result.raw};
    await File('${d.path}/$id.json').writeAsString(jsonEncode(rec));
    changes.value++;
    return ScanRecord(id, DateTime.now(), img.path, result);
  }

  static Future<List<ScanRecord>> list() async {
    if (_cache != null && _cacheVersion == changes.value) return _cache!;
    final d = await _dir();
    final paths = d.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).map((f) => f.path).toList();
    // JSON files contain base64 images -> decode off the UI thread so scrolling stays smooth
    final maps = await compute(_readAll, paths);
    final out = <ScanRecord>[];
    for (final j in maps) {
      try {
        out.add(ScanRecord(j['id'], DateTime.parse(j['time']), j['image'],
            AnalysisResult.fromJson(Map<String, dynamic>.from(j['result']))));
      } catch (_) {/* skip damaged record */}
    }
    out.sort((a, b) => b.time.compareTo(a.time));
    _cache = out;
    _cacheVersion = changes.value;
    return out;
  }

  static List<ScanRecord>? _cache;
  static int _cacheVersion = -1;

  static List<Map<String, dynamic>> _readAll(List<String> paths) {
    final out = <Map<String, dynamic>>[];
    for (final p in paths) {
      try {
        out.add(jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>);
      } catch (_) {}
    }
    return out;
  }

  static Future<void> delete(String id) async {
    final d = await _dir();
    for (final ext in ['json', 'jpg']) {
      final f = File('${d.path}/$id.$ext');
      if (await f.exists()) await f.delete();
    }
    changes.value++;
  }

  static Future<void> clear() async {
    final d = await _dir();
    if (await d.exists()) await d.delete(recursive: true);
    changes.value++;
  }
}
