import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/actuator_state.dart';
import '../models/sensor_data.dart';
import '../models/threshold_settings.dart';

class GreenhouseApiService {
  final http.Client _client;

  GreenhouseApiService({http.Client? client}) : _client = client ?? http.Client();

  String _cleanBase(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  /// Fetches live sensor telemetry from either Render REST API or Firebase RTDB REST.
  Future<SensorData?> fetchLiveSensors({
    required BackendMode mode,
    required String renderBaseUrl,
    required String firebaseDbUrl,
  }) async {
    if (mode == BackendMode.demoSimulation) return null;

    final Uri uri = mode == BackendMode.renderRestApi
        ? Uri.parse('${_cleanBase(renderBaseUrl)}/api/sensors')
        : Uri.parse(
            '${_cleanBase(firebaseDbUrl)}/greenhouse/${AppConfig.bayId}/sensors.json',
          );

    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return SensorData.fromJson(decoded);
        }
      }
    } catch (_) {
      // Caller handles fallback gracefully.
    }
    return null;
  }

  /// Pushes manual/auto mode and actuator relay states to ESP32 via backend.
  Future<bool> pushActuatorControl({
    required BackendMode mode,
    required String renderBaseUrl,
    required String firebaseDbUrl,
    required ControlMode controlMode,
    required ActuatorState actuators,
  }) async {
    if (mode == BackendMode.demoSimulation) return true;

    final payload = {
      'mode': controlMode == ControlMode.auto ? 'auto' : 'manual',
      'actuators': actuators.toJson(),
      'updatedAt': DateTime.now().toIso8601String(),
    };

    try {
      if (mode == BackendMode.renderRestApi) {
        final uri = Uri.parse('${_cleanBase(renderBaseUrl)}/api/control');
        final res = await _client
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 6));
        return res.statusCode >= 200 && res.statusCode < 300;
      } else {
        final uri = Uri.parse(
          '${_cleanBase(firebaseDbUrl)}/greenhouse/${AppConfig.bayId}/control.json',
        );
        final res = await _client
            .put(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 6));
        return res.statusCode >= 200 && res.statusCode < 300;
      }
    } catch (_) {
      return false;
    }
  }

  /// Pushes updated threshold limits to ESP32 via backend.
  Future<bool> pushThresholds({
    required BackendMode mode,
    required String renderBaseUrl,
    required String firebaseDbUrl,
    required ThresholdSettings thresholds,
  }) async {
    if (mode == BackendMode.demoSimulation) return true;

    try {
      if (mode == BackendMode.renderRestApi) {
        final uri = Uri.parse('${_cleanBase(renderBaseUrl)}/api/thresholds');
        final res = await _client
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(thresholds.toJson()),
            )
            .timeout(const Duration(seconds: 6));
        return res.statusCode >= 200 && res.statusCode < 300;
      } else {
        final uri = Uri.parse(
          '${_cleanBase(firebaseDbUrl)}/greenhouse/${AppConfig.bayId}/thresholds.json',
        );
        final res = await _client
            .put(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(thresholds.toJson()),
            )
            .timeout(const Duration(seconds: 6));
        return res.statusCode >= 200 && res.statusCode < 300;
      }
    } catch (_) {
      return false;
    }
  }

  /// Triggers ESP32-CAM to capture and upload a fresh snapshot to Cloudinary.
  Future<bool> triggerCameraCapture({
    required BackendMode mode,
    required String firebaseDbUrl,
  }) async {
    if (mode != BackendMode.firebaseRtdbRest) return false;
    try {
      final uri = Uri.parse(
        '${_cleanBase(firebaseDbUrl)}/greenhouse/${AppConfig.bayId}/camera/captureNow.json',
      );
      final res = await _client
          .put(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: 'true',
          )
          .timeout(const Duration(seconds: 6));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// Saves a user-uploaded Cloudinary leaf photo URL into Firebase RTDB.
  Future<void> saveUploadedLeafUrl({
    required String firebaseDbUrl,
    required String imageUrl,
  }) async {
    try {
      final uri = Uri.parse(
        '${_cleanBase(firebaseDbUrl)}/greenhouse/${AppConfig.bayId}/camera/lastUploadedUrl.json',
      );
      await _client
          .put(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(imageUrl),
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
  }

  /// Fetches latest ESP32-CAM Cloudinary snapshot URL when connected to live backend.
  Future<String?> fetchLatestCameraUrl({
    required BackendMode mode,
    required String renderBaseUrl,
    required String firebaseDbUrl,
  }) async {
    if (mode == BackendMode.demoSimulation) return null;

    try {
      if (mode == BackendMode.renderRestApi) {
        final uri = Uri.parse('${_cleanBase(renderBaseUrl)}/api/camera/latest');
        final res = await _client.get(uri).timeout(const Duration(seconds: 6));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          return data['imageUrl']?.toString();
        }
      } else {
        final uri = Uri.parse(
          '${_cleanBase(firebaseDbUrl)}/greenhouse/${AppConfig.bayId}/camera/latestUrl.json',
        );
        final res = await _client.get(uri).timeout(const Duration(seconds: 6));
        if (res.statusCode == 200 && res.body != 'null') {
          return jsonDecode(res.body)?.toString();
        }
      }
    } catch (_) {}
    return null;
  }
}
