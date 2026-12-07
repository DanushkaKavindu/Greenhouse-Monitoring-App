import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/diagnosis_result.dart';
import '../models/sensor_data.dart';
import '../models/threshold_settings.dart';
import 'cloudinary_service.dart';

class GeminiAiService {
  final http.Client _client;
  final CloudinaryService _cloudinary;

  GeminiAiService({
    http.Client? client,
    CloudinaryService? cloudinary,
  })  : _client = client ?? http.Client(),
        _cloudinary = cloudinary ?? CloudinaryService();

  String _cleanBase(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  bool get _isFirebaseReady => Firebase.apps.isNotEmpty;

  String _stripCodeFences(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('```')) {
      final firstNewline = trimmed.indexOf('\n');
      final lastFence = trimmed.lastIndexOf('```');
      if (firstNewline != -1 && lastFence > firstNewline) {
        return trimmed.substring(firstNewline + 1, lastFence).trim();
      }
    }
    return trimmed;
  }

  /// Diagnoses plant leaf images using Firebase AI Logic (`firebase_ai`) directly
  /// with zero backend server, or falls back to curated offline presets.
  Future<DiagnosisResult> diagnoseLeaf({
    required BackendMode mode,
    required String renderBaseUrl,
    required String activePresetKey,
    Uint8List? customImageBytes,
    String? liveCameraUrl,
    SensorData? sensors,
  }) async {
    // 1. Resolve image bytes (user uploaded photo or live ESP32-CAM Cloudinary URL)
    Uint8List? imageBytes = customImageBytes;
    if (imageBytes == null &&
        liveCameraUrl != null &&
        liveCameraUrl.isNotEmpty) {
      imageBytes = await _cloudinary.fetchImageBytes(liveCameraUrl);
    }

    // 2. Call Gemini Vision directly via Firebase AI Logic (100% Free Gemini Developer API)
    if (_isFirebaseReady && imageBytes != null) {
      try {
        final model = FirebaseAI.googleAI().generativeModel(
          model: AppConfig.geminiModelName,
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
          ),
        );

        final sensorSummary = sensors != null
            ? 'Temperature: ${sensors.temperature.toStringAsFixed(1)}°C, '
                'Humidity: ${sensors.humidity.round()}%, '
                'Soil Moisture: ${sensors.moisture.round()}%, '
                'Light: ${sensors.lightLux.round()} lux, '
                'NPK: ${sensors.nitrogen.round()}/${sensors.phosphorus.round()}/${sensors.potassium.round()} mg/kg.'
            : 'Not provided.';

        final prompt = '''
You are an expert greenhouse plant pathologist.
Analyze this plant leaf photo along with the current greenhouse sensor readings: $sensorSummary

Return ONLY a valid JSON object with these exact keys:
{
  "disease": "Disease name or 'Healthy Foliage — No Disease'",
  "severity": "Healthy | Mild | Moderate | High",
  "confidence": 85,
  "isHealthy": true or false,
  "summary": "Concise 1-2 sentence visual diagnosis referencing the leaf condition and greenhouse environment.",
  "solutions": [
    "Actionable step 1",
    "Actionable step 2",
    "Actionable step 3"
  ],
  "treatmentEvent": "Short calendar event title for follow-up care"
}
''';

        final response = await model.generateContent([
          Content.multi([
            TextPart(prompt),
            InlineDataPart('image/jpeg', imageBytes),
          ]),
        ]).timeout(const Duration(seconds: 25));

        final text = response.text;
        if (text != null && text.trim().isNotEmpty) {
          final cleaned = _stripCodeFences(text);
          final jsonMap = jsonDecode(cleaned) as Map<String, dynamic>;
          return DiagnosisResult.fromJson(jsonMap);
        }
      } catch (e) {
        debugPrint('Firebase AI Vision fallback: $e');
      }
    }

    // 3. Optional legacy Render REST proxy if explicitly selected
    if (mode == BackendMode.renderRestApi && renderBaseUrl.isNotEmpty) {
      try {
        final uri = Uri.parse('${_cleanBase(renderBaseUrl)}/api/diagnose');
        final res = await _client
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'preset': activePresetKey,
                if (imageBytes != null) 'imageBase64': base64Encode(imageBytes),
              }),
            )
            .timeout(const Duration(seconds: 15));

        if (res.statusCode == 200) {
          final json = jsonDecode(res.body) as Map<String, dynamic>;
          return DiagnosisResult.fromJson(json);
        }
      } catch (_) {}
    }

    // 4. Clean offline demo fallback
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (activePresetKey == 'healthy') return DiagnosisResult.healthyPreset;
    if (activePresetKey == 'custom') return DiagnosisResult.customFallbackPreset;
    return DiagnosisResult.blightPreset;
  }

  /// Sends a sensor-aware prompt directly to Gemini via Firebase AI Logic (`firebase_ai`),
  /// with clean offline fallback if network or App Check is unavailable.
  Future<String> askPlantAi({
    required BackendMode mode,
    required String renderBaseUrl,
    required String prompt,
    required SensorData sensors,
    required ThresholdSettings thresholds,
    required int activeAlertCount,
  }) async {
    // 1. Direct Firebase AI Logic call (no Node backend needed!)
    if (_isFirebaseReady) {
      try {
        final model = FirebaseAI.googleAI().generativeModel(
          model: AppConfig.geminiModelName,
        );

        final fullPrompt = '''
You are Verdant Plant AI, a helpful smart greenhouse assistant.
Current live greenhouse readings:
- Temperature: ${sensors.temperature.toStringAsFixed(1)}°C (Max limit: ${thresholds.tempMax.round()}°C)
- Humidity: ${sensors.humidity.round()}% (Max limit: ${thresholds.humMax.round()}%)
- Soil Moisture: ${sensors.moisture.round()}% (Min limit: ${thresholds.moistMin.round()}%)
- Light: ${sensors.lightLux.round()} lux (Min limit: ${thresholds.lightMin.round()} lux)
- Soil NPK: N=${sensors.nitrogen.round()}, P=${sensors.phosphorus.round()}, K=${sensors.potassium.round()} mg/kg (Targets: ${thresholds.nMin}/${thresholds.pMin}/${thresholds.kMin})
- Active Alerts: $activeAlertCount

Answer the user's question concisely (2-4 sentences) with practical greenhouse advice based on these live readings. If the user writes in Sinhala, reply in Sinhala.

User question: $prompt
''';

        final response = await model
            .generateContent([Content.text(fullPrompt)])
            .timeout(const Duration(seconds: 20));

        final reply = response.text?.trim();
        if (reply != null && reply.isNotEmpty) {
          return reply;
        }
      } catch (e) {
        debugPrint('Firebase AI Chat fallback: $e');
      }
    }

    // 2. Optional legacy Render REST proxy if selected
    if (mode == BackendMode.renderRestApi && renderBaseUrl.isNotEmpty) {
      try {
        final uri = Uri.parse('${_cleanBase(renderBaseUrl)}/api/chat');
        final res = await _client
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'prompt': prompt,
                'sensors': sensors.toJson(),
                'thresholds': thresholds.toJson(),
              }),
            )
            .timeout(const Duration(seconds: 12));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final reply = data['reply']?.toString();
          if (reply != null && reply.isNotEmpty) return reply;
        }
      } catch (_) {}
    }

    // 3. Offline fallback
    final lower = prompt.toLowerCase();
    if (lower.contains('npk') || lower.contains('nutrient')) {
      return 'Your RS485 soil probe reads N: ${sensors.nitrogen.round()}, P: ${sensors.phosphorus.round()}, K: ${sensors.potassium.round()} mg/kg. Targets are ${thresholds.nMin}/${thresholds.pMin}/${thresholds.kMin} mg/kg.';
    }
    if (lower.contains('blight') ||
        lower.contains('disease') ||
        lower.contains('spot')) {
      return 'For Early Blight, prune spotted lower leaves, apply neem or copper fungicide at dusk, and keep humidity below 65% using your Cooling Fan.';
    }
    final statusLine = activeAlertCount == 0
        ? 'All readings are inside your target thresholds.'
        : 'You currently have $activeAlertCount active threshold alert(s) — check Controls & Limits to review.';
    return 'Greenhouse A is currently ${sensors.temperature.toStringAsFixed(1)}°C, ${sensors.humidity.round()}% humidity, ${sensors.moisture.round()}% soil moisture, and ${(sensors.lightLux / 1000).toStringAsFixed(1)}k lux. $statusLine';
  }
}
