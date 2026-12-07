import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/calendar/v3.dart' as gcal;
import '../config/app_config.dart';
import '../models/calendar_event_item.dart';

class GoogleCalendarService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: AppConfig.googleCalendarScopes,
  );

  GoogleSignInAccount? _currentUser;

  String? get connectedEmail => _currentUser?.email;
  bool get isSignedIn => _currentUser != null;

  /// Silently restores an existing Google Sign-In session on app startup.
  Future<String?> trySilentSignIn() async {
    try {
      final account = await _googleSignIn.signInSilently();
      _currentUser = account;
      return account?.email;
    } catch (_) {
      return null;
    }
  }

  /// Launches Google Sign-In OAuth flow for Calendar access.
  /// Returns the signed-in email, or null if cancelled or OAuth is not configured.
  Future<String?> connectAccount() async {
    try {
      final account = await _googleSignIn.signIn();
      _currentUser = account;
      return account?.email;
    } catch (_) {
      return null;
    }
  }

  Future<void> disconnectAccount() async {
    try {
      await _googleSignIn.disconnect();
    } catch (_) {
      try {
        await _googleSignIn.signOut();
      } catch (_) {}
    }
    _currentUser = null;
  }

  /// Creates an event in the user's primary Google Calendar when OAuth is active.
  /// Returns the created Google Calendar event ID, or null if not signed in / failed.
  Future<String?> insertEvent(CalendarEventItem item) async {
    if (_currentUser == null) return null;
    try {
      final authClient = await _googleSignIn.authenticatedClient();
      if (authClient == null) return null;

      final calendarApi = gcal.CalendarApi(authClient);
      final startTime = DateTime(
        item.date.year,
        item.date.month,
        item.date.day,
        9,
        0,
      );
      final endTime = startTime.add(const Duration(minutes: 45));

      final event = gcal.Event(
        summary: '[Verdant] ${item.title}',
        description: '${item.detail}\nScheduled time: ${item.timeLabel}',
        start: gcal.EventDateTime(dateTime: startTime),
        end: gcal.EventDateTime(dateTime: endTime),
      );

      final created = await calendarApi.events.insert(event, 'primary');
      return created.id;
    } catch (_) {
      return null;
    }
  }
}
