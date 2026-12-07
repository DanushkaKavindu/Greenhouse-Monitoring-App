enum BackendMode {
  demoSimulation,
  renderRestApi,
  firebaseRtdbRest,
}

class AppConfig {
  /// Optional Render backend URL (not required when using Firebase AI Logic + Cloudinary).
  static const String defaultRenderBaseUrl =
      'https://greenhouse-automation-system.onrender.com';

  /// Live Firebase Realtime Database URL for smart-greenhouse-63c5f.
  static const String defaultFirebaseDbUrl =
      'https://smart-greenhouse-63c5f-default-rtdb.asia-southeast1.firebasedatabase.app';

  /// Cloudinary free-tier unsigned upload config for ESP32-CAM & leaf photos.
  static const String cloudinaryCloudName = 'g7dm9yce';
  static const String cloudinaryUploadPreset = 'verdant_cam';
  static const String cloudinaryFolder = 'greenhouse';

  /// Gemini model used via Firebase AI Logic (Gemini Developer API free tier).
  static const String geminiModelName = 'gemini-2.5-flash';

  /// Greenhouse bay identifier in database/API paths.
  static const String bayId = 'bay01';

  /// Polling interval for live telemetry updates.
  static const Duration telemetryPollInterval = Duration(seconds: 3);

  /// Google Calendar OAuth2 scope for creating and reading greenhouse events.
  static const List<String> googleCalendarScopes = <String>[
    'https://www.googleapis.com/auth/calendar.events',
  ];
}
