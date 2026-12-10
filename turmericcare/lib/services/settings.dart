import 'package:shared_preferences/shared_preferences.dart';

/// Small persistent settings store.
class AppSettings {
  static late SharedPreferences _p;

  // Android emulator reaches the laptop's localhost at 10.0.2.2.
  // On a real phone use http://<laptop-ip>:8080 (same Wi-Fi) or the Cloud Run URL.
  static const defaultServer = 'http://10.0.2.2:8080';

  static Future<void> init() async => _p = await SharedPreferences.getInstance();

  static String get serverUrl => _p.getString('server_url') ?? defaultServer;
  static Future<void> setServerUrl(String v) => _p.setString('server_url', v.trim().replaceAll(RegExp(r'/+$'), ''));

  static bool get demoMode => _p.getBool('demo_mode') ?? false;
  static Future<void> setDemoMode(bool v) => _p.setBool('demo_mode', v);

  static bool get onboarded => _p.getBool('onboarded') ?? false;
  static Future<void> setOnboarded() => _p.setBool('onboarded', true);
}
