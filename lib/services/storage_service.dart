import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/threshold_settings.dart';

class StorageService {
  static const String _keyThresholds = 'verdant_thresholds_v1';
  static const String _keyBackendMode = 'verdant_backend_mode_v1';
  static const String _keyRenderUrl = 'verdant_render_url_v1';
  static const String _keyFirebaseUrl = 'verdant_firebase_url_v1';

  Future<ThresholdSettings> loadThresholds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyThresholds);
    if (raw == null || raw.isEmpty) return ThresholdSettings.defaults();
    try {
      return ThresholdSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return ThresholdSettings.defaults();
    }
  }

  Future<void> saveThresholds(ThresholdSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThresholds, jsonEncode(settings.toJson()));
  }

  Future<BackendMode> loadBackendMode() async {
    final prefs = await SharedPreferences.getInstance();
    final idx = prefs.getInt(_keyBackendMode) ?? 0;
    if (idx < 0 || idx >= BackendMode.values.length) {
      return BackendMode.demoSimulation;
    }
    return BackendMode.values[idx];
  }

  Future<void> saveBackendMode(BackendMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyBackendMode, mode.index);
  }

  Future<String> loadRenderUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRenderUrl) ?? AppConfig.defaultRenderBaseUrl;
  }

  Future<void> saveRenderUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyRenderUrl, url.trim());
  }

  Future<String> loadFirebaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyFirebaseUrl);
    if (saved == null ||
        saved.isEmpty ||
        saved.contains('your-greenhouse-project')) {
      return AppConfig.defaultFirebaseDbUrl;
    }
    return saved;
  }

  Future<void> saveFirebaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFirebaseUrl, url.trim());
  }
}
