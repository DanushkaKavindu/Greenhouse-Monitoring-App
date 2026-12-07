import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../models/actuator_state.dart';
import '../models/calendar_event_item.dart';
import '../models/diagnosis_result.dart';
import '../models/sensor_data.dart';
import '../models/threshold_settings.dart';
import '../services/cloudinary_service.dart';
import '../services/gemini_ai_service.dart';
import '../services/google_calendar_service.dart';
import '../services/greenhouse_api_service.dart';
import '../services/storage_service.dart';

class GreenhouseProvider extends ChangeNotifier {
  final StorageService _storage;
  final GreenhouseApiService _api;
  final GeminiAiService _gemini;
  final GoogleCalendarService _gcal;
  final CloudinaryService _cloudinary;

  final Random _rng = Random();
  Timer? _pollTimer;

  // Navigation
  int _activeTabIndex = 0;

  // Backend Connection
  BackendMode _backendMode = BackendMode.demoSimulation;
  String _renderBaseUrl = AppConfig.defaultRenderBaseUrl;
  String _firebaseDbUrl = AppConfig.defaultFirebaseDbUrl;
  bool _isEspOnline = true;

  // Telemetry & Control
  SensorData _sensors = SensorData.initial();
  ThresholdSettings _thresholds = ThresholdSettings.defaults();
  bool _hasUnsavedThresholds = false;
  ControlMode _controlMode = ControlMode.auto;
  ActuatorState _actuators = ActuatorState.initial();

  // Live sensor history for CareInsightsChart (non-demo mode)
  final List<SensorData> _liveHistory = <SensorData>[];

  // Chart state
  String _chartRange = 'day'; // day | week | month
  String _chartMetric = 'moisture'; // moisture | temp | humidity | light
  int _selectedBarIndex = 6;

  // Plant AI state
  bool _isAiChatView = false;
  String _activeCamPreset = 'blight'; // blight | healthy | custom
  Uint8List? _customLeafBytes;
  String? _liveCameraUrl;
  String? _lastUploadedCloudinaryUrl;
  DateTime _camTimestamp = DateTime.now();
  bool _isAnalyzing = false;
  DiagnosisResult _diagnosis = DiagnosisResult.blightPreset;
  bool _isChatSending = false;
  final List<ChatMessage> _chatHistory = [
    ChatMessage(
      isUser: false,
      text:
          'Hi! I am monitoring Greenhouse A in real time. Tap a suggestion above or ask anything about your plants.',
      timestamp: DateTime.now(),
    ),
  ];

  // Google Calendar Sync state (starts disconnected until real OAuth Sign-In)
  bool _gcalConnected = false;
  String _gcalAccountEmail = '';
  DateTime? _lastSyncedAt;
  SyncFrequency _syncFrequency = SyncFrequency.realtime;
  bool _syncSensorsPref = true;
  bool _syncWateringPref = true;
  bool _syncAiPref = true;
  late DateTime _selectedCalendarDate;
  late List<CalendarEventItem> _calendarEvents;

  // Toast feedback
  String? _toastMessage;
  Timer? _toastTimer;

  GreenhouseProvider({
    StorageService? storage,
    GreenhouseApiService? api,
    GeminiAiService? gemini,
    GoogleCalendarService? gcal,
    CloudinaryService? cloudinary,
  })  : _storage = storage ?? StorageService(),
        _api = api ?? GreenhouseApiService(),
        _gemini = gemini ?? GeminiAiService(),
        _gcal = gcal ?? GoogleCalendarService(),
        _cloudinary = cloudinary ?? CloudinaryService() {
    final now = DateTime.now();
    _selectedCalendarDate = DateTime(now.year, now.month, now.day);
    _calendarEvents = _seedCalendarEvents(_selectedCalendarDate);
    _init();
  }

  SensorData _zeroSensors() => SensorData(
        temperature: 0,
        humidity: 0,
        moisture: 0,
        lightLux: 0,
        nitrogen: 0,
        phosphorus: 0,
        potassium: 0,
        updatedAt: DateTime.now(),
      );

  bool get isLiveMode => _backendMode != BackendMode.demoSimulation;
  bool get _isWaitingForLiveEsp => isLiveMode && !_isEspOnline;

  List<CalendarEventItem> _seedCalendarEvents(DateTime today) {
    return [
      CalendarEventItem(
        id: 'ev1',
        date: today,
        timeLabel: '08:00 AM',
        title: 'Daily Sensor Snapshot Log',
        detail: '25.4°C • 61% RH • NPK 142/58/195',
        category: CalendarEventCategory.sensors,
        synced: false,
      ),
      CalendarEventItem(
        id: 'ev2',
        date: today,
        timeLabel: '05:30 PM',
        title: 'Zone A Irrigation Cycle',
        detail: 'Auto water pump check (Min 55%)',
        category: CalendarEventCategory.watering,
        synced: false,
      ),
      CalendarEventItem(
        id: 'ev3',
        date: today.add(const Duration(days: 1)),
        timeLabel: '09:00 AM',
        title: 'NPK Nutrient Boost (Bay 01)',
        detail: 'Balanced liquid fertilizer top-up',
        category: CalendarEventCategory.watering,
        synced: false,
      ),
      CalendarEventItem(
        id: 'ev4',
        date: today.add(const Duration(days: 2)),
        timeLabel: '10:30 AM',
        title: 'ESP32-CAM Foliage Inspection',
        detail: 'Verify leaf recovery with Gemini AI',
        category: CalendarEventCategory.ai,
        synced: false,
      ),
    ];
  }

  Future<void> _init() async {
    _thresholds = await _storage.loadThresholds();
    _backendMode = await _storage.loadBackendMode();
    _renderBaseUrl = await _storage.loadRenderUrl();
    _firebaseDbUrl = await _storage.loadFirebaseUrl();

    if (_backendMode == BackendMode.demoSimulation) {
      _sensors = SensorData.initial();
      _isEspOnline = true;
      _applyAutoActuators();
    } else {
      _sensors = _zeroSensors();
      _isEspOnline = false;
      _actuators = const ActuatorState(pump: false, growLight: false, fan: false);
    }

    // Attempt silent Google Sign-In if user already authorized earlier
    final restoredEmail = await _gcal.trySilentSignIn();
    if (restoredEmail != null && restoredEmail.isNotEmpty) {
      _gcalConnected = true;
      _gcalAccountEmail = restoredEmail;
      _lastSyncedAt = DateTime.now();
    }

    notifyListeners();
    _startTelemetryLoop();
  }

  // Getters
  int get activeTabIndex => _activeTabIndex;
  BackendMode get backendMode => _backendMode;
  String get renderBaseUrl => _renderBaseUrl;
  String get firebaseDbUrl => _firebaseDbUrl;
  bool get isEspOnline => _isEspOnline;

  SensorData get sensors => _sensors;
  ThresholdSettings get thresholds => _thresholds;
  bool get hasUnsavedThresholds => _hasUnsavedThresholds;
  ControlMode get controlMode => _controlMode;
  ActuatorState get actuators => _actuators;
  List<SensorData> get liveHistory => List.unmodifiable(_liveHistory);

  String get chartRange => _chartRange;
  String get chartMetric => _chartMetric;
  int get selectedBarIndex => _selectedBarIndex;

  bool get isAiChatView => _isAiChatView;
  String get activeCamPreset => _activeCamPreset;
  Uint8List? get customLeafBytes => _customLeafBytes;
  String? get liveCameraUrl => _liveCameraUrl;
  String? get lastUploadedCloudinaryUrl => _lastUploadedCloudinaryUrl;
  DateTime get camTimestamp => _camTimestamp;
  bool get isAnalyzing => _isAnalyzing;
  DiagnosisResult get diagnosis => _diagnosis;
  bool get isChatSending => _isChatSending;
  List<ChatMessage> get chatHistory => List.unmodifiable(_chatHistory);

  bool get gcalConnected => _gcalConnected;
  String get gcalAccountEmail => _gcalAccountEmail;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  SyncFrequency get syncFrequency => _syncFrequency;
  bool get syncSensorsPref => _syncSensorsPref;
  bool get syncWateringPref => _syncWateringPref;
  bool get syncAiPref => _syncAiPref;
  DateTime get selectedCalendarDate => _selectedCalendarDate;
  List<CalendarEventItem> get calendarEvents =>
      List.unmodifiable(_calendarEvents);
  String? get toastMessage => _toastMessage;

  List<GreenhouseAlert> get activeAlerts {
    if (_isWaitingForLiveEsp) {
      return const [
        GreenhouseAlert(
          title: 'Waiting for ESP32',
          description:
              'No live sensor data in Firebase RTDB (/greenhouse/bay01/sensors) yet.',
        ),
      ];
    }

    final alerts = <GreenhouseAlert>[];
    if (_sensors.temperature > _thresholds.tempMax) {
      alerts.add(GreenhouseAlert(
        title: 'High Temperature',
        description:
            'Current ${_sensors.temperature.toStringAsFixed(1)}°C exceeds ${_thresholds.tempMax.round()}°C limit.',
      ));
    }
    if (_sensors.humidity > _thresholds.humMax) {
      alerts.add(GreenhouseAlert(
        title: 'High Humidity',
        description:
            'Current ${_sensors.humidity.round()}% exceeds ${_thresholds.humMax.round()}% limit.',
      ));
    }
    if (_sensors.moisture < _thresholds.moistMin) {
      alerts.add(GreenhouseAlert(
        title: 'Low Soil Moisture',
        description:
            'Current ${_sensors.moisture.round()}% is below ${_thresholds.moistMin.round()}% limit.',
      ));
    }
    if (_sensors.lightLux < _thresholds.lightMin) {
      alerts.add(GreenhouseAlert(
        title: 'Low Light Intensity',
        description:
            'Current ${(_sensors.lightLux / 1000).toStringAsFixed(1)}k lux is below ${(_thresholds.lightMin / 1000).round()}k lux.',
      ));
    }
    if (_sensors.nitrogen < _thresholds.nMin ||
        _sensors.phosphorus < _thresholds.pMin ||
        _sensors.potassium < _thresholds.kMin) {
      alerts.add(const GreenhouseAlert(
        title: 'NPK Nutrient Dip',
        description: 'One or more soil NPK levels dropped below target.',
      ));
    }
    return alerts;
  }

  int get healthScore {
    if (_isWaitingForLiveEsp) return 0;
    final score = 98 - activeAlerts.length * 11 - (_actuators.pump ? 2 : 0);
    return score.clamp(52, 100);
  }

  String get irrigationStatusLabel {
    if (_isWaitingForLiveEsp) return 'Waiting for ESP32...';
    if (_actuators.pump) return 'Pump Running';
    if (_sensors.moisture < _thresholds.moistMin) return 'Needs Water';
    return 'Optimal';
  }

  bool get isNpkBalanced {
    if (_isWaitingForLiveEsp) return false;
    return _sensors.nitrogen >= _thresholds.nMin &&
        _sensors.phosphorus >= _thresholds.pMin &&
        _sensors.potassium >= _thresholds.kMin;
  }

  // Navigation & Toast
  void setActiveTab(int index) {
    if (_activeTabIndex == index) return;
    _activeTabIndex = index;
    notifyListeners();
  }

  void showToast(String message) {
    _toastMessage = message;
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(milliseconds: 2600), () {
      _toastMessage = null;
      notifyListeners();
    });
    notifyListeners();
  }

  // Backend Connection Settings
  Future<void> updateBackendConfig({
    required BackendMode mode,
    required String renderUrl,
    required String firebaseUrl,
  }) async {
    _backendMode = mode;
    _renderBaseUrl = renderUrl.trim();
    _firebaseDbUrl = firebaseUrl.trim();
    await _storage.saveBackendMode(mode);
    await _storage.saveRenderUrl(_renderBaseUrl);
    await _storage.saveFirebaseUrl(_firebaseDbUrl);

    if (mode == BackendMode.demoSimulation) {
      _sensors = SensorData.initial();
      _isEspOnline = true;
      _applyAutoActuators();
    } else {
      _sensors = _zeroSensors();
      _liveHistory.clear();
      _isEspOnline = false;
      _actuators = const ActuatorState(pump: false, growLight: false, fan: false);
    }
    notifyListeners();

    _startTelemetryLoop();
    showToast(
      mode == BackendMode.demoSimulation
          ? 'Switched to Live Demo Simulation'
          : mode == BackendMode.renderRestApi
              ? 'Connected to Render API (Waiting for ESP32)'
              : 'Connected to Firebase RTDB (Waiting for ESP32)',
    );
  }

  void _recordLiveReading(SensorData reading) {
    if (_liveHistory.isEmpty) {
      _liveHistory.add(reading);
      _selectedBarIndex = 0;
      return;
    }
    final last = _liveHistory.last;
    final elapsed = reading.updatedAt.difference(last.updatedAt);
    final changed = (reading.temperature - last.temperature).abs() >= 0.2 ||
        (reading.humidity - last.humidity).abs() >= 1.0 ||
        (reading.moisture - last.moisture).abs() >= 1.0 ||
        (reading.lightLux - last.lightLux).abs() >= 250.0;

    if (elapsed.inSeconds >= 30 || changed) {
      _liveHistory.add(reading);
      if (_liveHistory.length > 9) {
        _liveHistory.removeAt(0);
      }
      _selectedBarIndex = _liveHistory.length - 1;
    }
  }

  Future<void> _pollLiveOnce() async {
    if (_backendMode == BackendMode.demoSimulation) {
      _stepSimulation();
      return;
    }

    final remote = await _api.fetchLiveSensors(
      mode: _backendMode,
      renderBaseUrl: _renderBaseUrl,
      firebaseDbUrl: _firebaseDbUrl,
    );
    if (remote != null) {
      _sensors = remote;
      _isEspOnline = true;
      _recordLiveReading(remote);
      _applyAutoActuators();
      notifyListeners();
    } else {
      _sensors = _zeroSensors();
      _isEspOnline = false;
      notifyListeners();
    }
  }

  void _startTelemetryLoop() {
    _pollTimer?.cancel();
    if (_backendMode != BackendMode.demoSimulation) {
      _pollLiveOnce();
    }
    _pollTimer = Timer.periodic(
      AppConfig.telemetryPollInterval,
      (_) => _pollLiveOnce(),
    );
  }

  void _stepSimulation() {
    final nextMoist =
        (_sensors.moisture + (_actuators.pump ? 1.4 : -0.35)).clamp(25.0, 95.0);
    final nextTemp = (_sensors.temperature +
            (_actuators.fan ? -0.35 : (_rng.nextDouble() - 0.45) * 0.25))
        .clamp(18.0, 37.0);
    final nextHum = (_sensors.humidity +
            (_actuators.fan
                ? -0.9
                : (_actuators.pump ? 0.4 : (_rng.nextDouble() - 0.5) * 0.4)))
        .clamp(35.0, 92.0);
    final nextLight = (_sensors.lightLux +
            (_actuators.growLight
                ? 650.0
                : (_rng.nextDouble() - 0.5) * 260.0))
        .clamp(2000.0, 24000.0);

    _sensors = _sensors.copyWith(
      moisture: nextMoist,
      temperature: nextTemp,
      humidity: nextHum,
      lightLux: nextLight,
      updatedAt: DateTime.now(),
    );
    _isEspOnline = true;
    _applyAutoActuators();
    notifyListeners();
  }

  void _applyAutoActuators() {
    if (_controlMode != ControlMode.auto || _isWaitingForLiveEsp) return;
    _actuators = ActuatorState(
      pump: _sensors.moisture < _thresholds.moistMin,
      growLight: _sensors.lightLux < _thresholds.lightMin,
      fan: _sensors.temperature > _thresholds.tempMax ||
          _sensors.humidity > _thresholds.humMax,
    );
  }

  // Controls & Thresholds
  Future<void> setControlMode(ControlMode mode) async {
    _controlMode = mode;
    _applyAutoActuators();
    notifyListeners();
    await _api.pushActuatorControl(
      mode: _backendMode,
      renderBaseUrl: _renderBaseUrl,
      firebaseDbUrl: _firebaseDbUrl,
      controlMode: _controlMode,
      actuators: _actuators,
    );
    showToast(mode == ControlMode.auto
        ? 'Auto Threshold mode enabled'
        : 'Manual Override mode enabled');
  }

  Future<void> toggleActuator(String key) async {
    if (_controlMode == ControlMode.auto) {
      _controlMode = ControlMode.manual;
    }
    late String label;
    late bool newVal;
    if (key == 'pump') {
      newVal = !_actuators.pump;
      _actuators = _actuators.copyWith(pump: newVal);
      label = 'Water Pump';
    } else if (key == 'light') {
      newVal = !_actuators.growLight;
      _actuators = _actuators.copyWith(growLight: newVal);
      label = 'Grow Light';
    } else {
      newVal = !_actuators.fan;
      _actuators = _actuators.copyWith(fan: newVal);
      label = 'Cooling Fan';
    }
    notifyListeners();
    await _api.pushActuatorControl(
      mode: _backendMode,
      renderBaseUrl: _renderBaseUrl,
      firebaseDbUrl: _firebaseDbUrl,
      controlMode: _controlMode,
      actuators: _actuators,
    );
    showToast('$label turned ${newVal ? 'ON' : 'OFF'} (Manual)');
  }

  void updateThresholds(ThresholdSettings updated) {
    _thresholds = updated;
    _hasUnsavedThresholds = true;
    _applyAutoActuators();
    notifyListeners();
  }

  Future<void> saveThresholdsToEsp32() async {
    await _storage.saveThresholds(_thresholds);
    final ok = await _api.pushThresholds(
      mode: _backendMode,
      renderBaseUrl: _renderBaseUrl,
      firebaseDbUrl: _firebaseDbUrl,
      thresholds: _thresholds,
    );
    _hasUnsavedThresholds = false;
    notifyListeners();
    showToast(ok
        ? 'Thresholds pushed to ESP32 controller'
        : 'Saved locally (ESP32 backend unreachable)');
  }

  Future<void> resetThresholds() async {
    _thresholds = ThresholdSettings.defaults();
    _hasUnsavedThresholds = false;
    _applyAutoActuators();
    await _storage.saveThresholds(_thresholds);
    final ok = await _api.pushThresholds(
      mode: _backendMode,
      renderBaseUrl: _renderBaseUrl,
      firebaseDbUrl: _firebaseDbUrl,
      thresholds: _thresholds,
    );
    notifyListeners();
    showToast(ok
        ? 'Thresholds reset & synced to ESP32'
        : 'Thresholds reset to defaults');
  }

  // Chart Controls
  void setChartRange(String range) {
    _chartRange = range;
    if (isLiveMode && _liveHistory.isNotEmpty) {
      _selectedBarIndex = _liveHistory.length - 1;
    } else {
      _selectedBarIndex = range == 'month' ? 3 : 6;
    }
    notifyListeners();
  }

  void setChartMetric(String metric) {
    _chartMetric = metric;
    notifyListeners();
  }

  void setSelectedBarIndex(int index) {
    _selectedBarIndex = index;
    notifyListeners();
  }

  // Plant AI Vision & Chat
  void setAiChatView(bool isChat) {
    _isAiChatView = isChat;
    notifyListeners();
  }

  void selectCamPreset(String preset) {
    _activeCamPreset = preset;
    if (preset == 'healthy') {
      _diagnosis = DiagnosisResult.healthyPreset;
    } else if (preset == 'blight') {
      _diagnosis = DiagnosisResult.blightPreset;
    }
    notifyListeners();
  }

  Future<void> setCustomLeafImage(Uint8List bytes) async {
    _customLeafBytes = bytes;
    _activeCamPreset = 'custom';
    notifyListeners();
    showToast('Photo loaded — uploading to Cloudinary...');

    final uploadedUrl = await _cloudinary.uploadImageBytes(
      bytes,
      filename: 'leaf_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    if (uploadedUrl != null) {
      _lastUploadedCloudinaryUrl = uploadedUrl;
      await _api.saveUploadedLeafUrl(
        firebaseDbUrl: _firebaseDbUrl,
        imageUrl: uploadedUrl,
      );
      showToast('Saved to Cloudinary — tap Analyze with Gemini AI');
    } else {
      showToast('Photo ready — tap Analyze with Gemini AI');
    }
  }

  Future<void> captureEspSnapshot() async {
    _camTimestamp = DateTime.now();
    _activeCamPreset = 'blight';
    if (_backendMode == BackendMode.firebaseRtdbRest) {
      await _api.triggerCameraCapture(
        mode: _backendMode,
        firebaseDbUrl: _firebaseDbUrl,
      );
      await Future<void>.delayed(const Duration(seconds: 2));
      _liveCameraUrl = await _api.fetchLatestCameraUrl(
        mode: _backendMode,
        renderBaseUrl: _renderBaseUrl,
        firebaseDbUrl: _firebaseDbUrl,
      );
    } else if (_backendMode == BackendMode.renderRestApi) {
      _liveCameraUrl = await _api.fetchLatestCameraUrl(
        mode: _backendMode,
        renderBaseUrl: _renderBaseUrl,
        firebaseDbUrl: _firebaseDbUrl,
      );
    }
    notifyListeners();
    showToast('ESP32-CAM snapshot captured');
  }

  Future<void> analyzeWithGemini() async {
    if (_isAnalyzing) return;
    _isAnalyzing = true;
    notifyListeners();

    final result = await _gemini.diagnoseLeaf(
      mode: _backendMode,
      renderBaseUrl: _renderBaseUrl,
      activePresetKey: _activeCamPreset,
      customImageBytes: _activeCamPreset == 'custom' ? _customLeafBytes : null,
      liveCameraUrl: _activeCamPreset == 'custom' ? null : _liveCameraUrl,
      sensors: _sensors,
    );

    _diagnosis = result;
    _isAnalyzing = false;
    notifyListeners();
    showToast('Gemini AI diagnosis complete');
  }

  Future<void> applyAiFanAndHumidityFix() async {
    _thresholds = _thresholds.copyWith(humMax: 65);
    _hasUnsavedThresholds = false;
    _controlMode = ControlMode.manual;
    _actuators = _actuators.copyWith(fan: true);
    await _storage.saveThresholds(_thresholds);
    await _api.pushThresholds(
      mode: _backendMode,
      renderBaseUrl: _renderBaseUrl,
      firebaseDbUrl: _firebaseDbUrl,
      thresholds: _thresholds,
    );
    await _api.pushActuatorControl(
      mode: _backendMode,
      renderBaseUrl: _renderBaseUrl,
      firebaseDbUrl: _firebaseDbUrl,
      controlMode: _controlMode,
      actuators: _actuators,
    );
    notifyListeners();
    showToast('Cooling Fan ON & Humidity limit set to 65%');
  }

  Future<void> syncDiagnosisTreatmentToCalendar() async {
    final today = DateTime.now();
    final newEvent = CalendarEventItem(
      id: 'ev_${DateTime.now().millisecondsSinceEpoch}',
      date: DateTime(today.year, today.month, today.day),
      timeLabel: '06:00 PM',
      title: _diagnosis.treatmentEventTitle,
      detail: _diagnosis.solutions.isNotEmpty
          ? 'Gemini AI Rx: ${_diagnosis.solutions.first}'
          : 'Gemini AI treatment follow-up',
      category: CalendarEventCategory.ai,
      synced: false,
    );
    await addCalendarEvent(newEvent);
  }

  Future<void> sendPlantAiPrompt(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isChatSending) return;
    _chatHistory.add(ChatMessage(
      isUser: true,
      text: trimmed,
      timestamp: DateTime.now(),
    ));
    _isChatSending = true;
    notifyListeners();

    final reply = await _gemini.askPlantAi(
      mode: _backendMode,
      renderBaseUrl: _renderBaseUrl,
      prompt: trimmed,
      sensors: _sensors,
      thresholds: _thresholds,
      activeAlertCount: activeAlerts.length,
    );

    _chatHistory.add(ChatMessage(
      isUser: false,
      text: reply,
      timestamp: DateTime.now(),
    ));
    _isChatSending = false;
    notifyListeners();
  }

  // Google Calendar Sync (Real OAuth only — no fake connected state)
  Future<void> toggleGoogleCalendarConnection() async {
    if (_gcalConnected) {
      await _gcal.disconnectAccount();
      _gcalConnected = false;
      _gcalAccountEmail = '';
      notifyListeners();
      showToast('Google Calendar disconnected');
    } else {
      final email = await _gcal.connectAccount();
      if (email != null && email.isNotEmpty) {
        _gcalConnected = true;
        _gcalAccountEmail = email;
        _lastSyncedAt = DateTime.now();
        notifyListeners();
        showToast('Connected to Google Calendar ($email)');
      } else {
        _gcalConnected = false;
        _gcalAccountEmail = '';
        notifyListeners();
        showToast('Google Sign-In cancelled or OAuth SHA-1 not configured');
      }
    }
  }

  Future<void> syncCalendarNow() async {
    if (!_gcalConnected || !_gcal.isSignedIn) {
      showToast('Connect your Google account first');
      return;
    }
    int syncedCount = 0;
    final updated = <CalendarEventItem>[];
    for (final ev in _calendarEvents) {
      if (!ev.synced) {
        final gId = await _gcal.insertEvent(ev);
        if (gId != null) {
          syncedCount++;
          updated.add(ev.copyWith(synced: true, googleEventId: gId));
        } else {
          updated.add(ev);
        }
      } else {
        updated.add(ev);
      }
    }
    _calendarEvents = updated;
    if (syncedCount > 0) {
      _lastSyncedAt = DateTime.now();
    }
    notifyListeners();
    showToast(syncedCount > 0
        ? 'Synced $syncedCount new event(s) to Google Calendar'
        : 'All events already synced (or API permission needed)');
  }

  void setSyncFrequency(SyncFrequency freq) {
    _syncFrequency = freq;
    notifyListeners();
  }

  void toggleSyncPref(String key) {
    if (key == 'sensors') _syncSensorsPref = !_syncSensorsPref;
    if (key == 'watering') _syncWateringPref = !_syncWateringPref;
    if (key == 'ai') _syncAiPref = !_syncAiPref;
    notifyListeners();
  }

  void selectCalendarDate(DateTime date) {
    _selectedCalendarDate = DateTime(date.year, date.month, date.day);
    notifyListeners();
  }

  Future<void> addCalendarEvent(CalendarEventItem event) async {
    String? googleId;
    if (_gcalConnected && _gcal.isSignedIn) {
      googleId = await _gcal.insertEvent(event);
    }
    final didSync = googleId != null;
    _calendarEvents = [
      event.copyWith(synced: didSync, googleEventId: googleId),
      ..._calendarEvents,
    ];
    _selectedCalendarDate =
        DateTime(event.date.year, event.date.month, event.date.day);
    if (didSync) {
      _lastSyncedAt = DateTime.now();
    }
    notifyListeners();
    showToast(didSync
        ? 'Event added & synced to Google Calendar'
        : 'Added locally — connect Google Calendar to sync');
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _toastTimer?.cancel();
    super.dispose();
  }
}
