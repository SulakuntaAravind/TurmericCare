import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Offset;
import 'package:dio/dio.dart';
import '../models.dart';
import 'auth.dart';
import 'settings.dart';

/// Thrown for problems the UI explains to the user.
class ApiException implements Exception {
  final String kind; // offline | timeout | server | bad_image
  final String message;
  ApiException(this.kind, this.message);
  @override
  String toString() => message;
}

class Api {
  static Dio _dio({Duration receive = const Duration(seconds: 60)}) {
    final d = Dio(BaseOptions(
      baseUrl: AppSettings.serverUrl,
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: receive,
    ));
    // Firebase ID token -> backend can check who is calling (only enforced if the server sets REQUIRE_FIREBASE_AUTH=1)
    d.interceptors.add(InterceptorsWrapper(onRequest: (o, h) async {
      final t = await AuthService.idToken();
      if (t != null) o.headers['Authorization'] = 'Bearer $t';
      h.next(o);
    }));
    return d;
  }

  static ApiException _map(Object e) {
    if (e is DioException) {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.connectionError:
          return ApiException('offline', 'Cannot reach the server. Check your internet connection or the server address in Settings.');
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          return ApiException('timeout', 'The server took too long to answer. Please try again.');
        case DioExceptionType.badResponse:
          final code = e.response?.statusCode ?? 0;
          final detail = (e.response?.data is Map) ? (e.response!.data['detail']?.toString() ?? '') : '';
          if (code == 413 || code == 422 || code == 400) {
            return ApiException('bad_image', detail.isEmpty ? 'The photo could not be read. Please take another photo.' : detail);
          }
          return ApiException('server', 'Server error ($code). Please try again later.');
        default:
          return ApiException('server', 'Something went wrong. Please try again.');
      }
    }
    return ApiException('server', 'Something went wrong. Please try again.');
  }

  static Future<Map<String, dynamic>> health() async {
    try {
      final r = await _dio().get('/health');
      return Map<String, dynamic>.from(r.data as Map);
    } catch (e) {
      throw _map(e);
    }
  }

  static Future<AnalysisResult> analyze(File image, {List<Offset> points = const []}) async {
    if (AppSettings.demoMode) return _demoAnalysis();
    try {
      final form = FormData.fromMap({
        'image': await MultipartFile.fromFile(image.path, filename: 'leaf.jpg'),
        'lang': 'en',
        'images': 'true',
        if (points.isNotEmpty) 'points': jsonEncode(points.map((p) => [p.dx, p.dy]).toList()),
      });
      final r = await _dio().post('/analyze', data: form);
      return AnalysisResult.fromJson(Map<String, dynamic>.from(r.data as Map));
    } catch (e) {
      throw _map(e);
    }
  }

  static Future<AskResult> ask(String question) async {
    if (AppSettings.demoMode) return _demoAsk();
    try {
      final r = await _dio(receive: const Duration(seconds: 120))
          .post('/ask', data: FormData.fromMap({'question': question}));
      return AskResult.fromJson(Map<String, dynamic>.from(r.data as Map));
    } catch (e) {
      throw _map(e);
    }
  }

  // ---------------- DEMO data (clearly labelled in the UI) ----------------
  static Future<AnalysisResult> _demoAnalysis() async {
    await Future.delayed(const Duration(seconds: 2));
    return AnalysisResult.fromJson({
      'demo': true,
      'status': 'ok',
      'disease': 'Blotch',
      'confidence': 0.93,
      'probabilities': {'Aphids_Disease': 0.01, 'Blotch': 0.93, 'Healthy_Leaf': 0.01, 'Leaf_Spot': 0.05},
      'severity': {'percent': 18.2, 'lesion_count': 4, 'note': 'DEMO value - not a real analysis.'},
      'images': {},
      'management': {
        'status': 'not_found',
        'message': 'DEMO mode: advice is shown only from the live server.',
      },
      'disclaimer': 'DEMO data. Switch off demo mode in Settings to analyse real photos.',
    });
  }

  static Future<AskResult> _demoAsk() async {
    await Future.delayed(const Duration(seconds: 2));
    return AskResult('not_found', 'DEMO mode: answers come only from the live server.', '', []);
  }
}
