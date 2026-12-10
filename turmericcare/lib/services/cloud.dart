import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';
import 'auth.dart';

/// Firestore layout (only the signed-in user can read/write their own data - see firestore.rules):
///   users/{uid}                 profile: name, phone, village, district, state, farmSizeAcres, updatedAt
///   users/{uid}/scans/{scanId}  scan summary: disease, status, confidence, severity, modelVersion, createdAt
/// Photos are NOT uploaded; they stay on the phone.
class CloudStore {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static DocumentReference<Map<String, dynamic>>? get _me {
    final u = AuthService.user;
    return u == null ? null : _db.collection('users').doc(u.uid);
  }

  static Future<Map<String, dynamic>> loadProfile() async {
    final ref = _me;
    if (ref == null) return {};
    final snap = await ref.get();
    return snap.data() ?? {};
  }

  static Future<void> saveProfile(Map<String, dynamic> data) async {
    final ref = _me;
    if (ref == null) return;
    await ref.set({...data, 'email': AuthService.user?.email, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }

  /// Fire-and-forget: a failed upload must never block the result screen.
  static Future<void> logScan(String scanId, AnalysisResult r) async {
    final ref = _me;
    if (ref == null || r.demo) return;
    try {
      await ref.collection('scans').doc(scanId).set({
        'disease': r.disease,
        'status': r.status,
        'confidence': r.confidence,
        'severityPercent': r.severity.percent,
        'lesionCount': r.severity.lesionCount,
        'severityMeasure': r.severity.measure,
        'modelVersion': r.raw['model_version'],
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  static Future<int> scanCount() async {
    final ref = _me;
    if (ref == null) return 0;
    try {
      final agg = await ref.collection('scans').count().get();
      return agg.count ?? 0;
    } catch (_) {
      return 0;
    }
  }
}
