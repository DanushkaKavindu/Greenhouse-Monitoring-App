enum CalendarEventCategory { sensors, watering, ai }

enum SyncFrequency { realtime, daily, weekly }

class CalendarEventItem {
  final String id;
  final DateTime date;
  final String timeLabel;
  final String title;
  final String detail;
  final CalendarEventCategory category;
  final bool synced;
  final String? googleEventId;

  const CalendarEventItem({
    required this.id,
    required this.date,
    required this.timeLabel,
    required this.title,
    required this.detail,
    required this.category,
    required this.synced,
    this.googleEventId,
  });

  CalendarEventItem copyWith({
    bool? synced,
    String? googleEventId,
  }) {
    return CalendarEventItem(
      id: id,
      date: date,
      timeLabel: timeLabel,
      title: title,
      detail: detail,
      category: category,
      synced: synced ?? this.synced,
      googleEventId: googleEventId ?? this.googleEventId,
    );
  }
}

class ChatMessage {
  final bool isUser;
  final String text;
  final DateTime timestamp;

  const ChatMessage({
    required this.isUser,
    required this.text,
    required this.timestamp,
  });
}
