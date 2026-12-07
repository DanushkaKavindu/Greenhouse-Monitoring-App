import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/calendar_event_item.dart';
import '../providers/greenhouse_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/add_event_bottom_sheet.dart';
import '../widgets/botanical_card.dart';
import '../widgets/eco_toggle.dart';

class CalendarSyncScreen extends StatelessWidget {
  const CalendarSyncScreen({super.key});

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<GreenhouseProvider>();
    final today = DateTime.now();
    final weekDays = List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day - 2 + i),
    );

    final dayEvents = p.calendarEvents
        .where((e) => _sameDay(e.date, p.selectedCalendarDate))
        .toList();
    final displayEvents = dayEvents.isNotEmpty ? dayEvents : p.calendarEvents;
    final syncedCount = p.calendarEvents.where((e) => e.synced).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Calendar Sync',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                  ),
                  Text(
                    'Google Calendar automation',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.pine,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onPressed: () => showAddEventBottomSheet(
                  context: context,
                  initialDate: p.selectedCalendarDate,
                  onSave: p.addCalendarEvent,
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text(
                  'Add Event',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Google Calendar Connection Card
          BotanicalCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F7F9),
                        borderRadius: BorderRadius.circular(14),
                        border:
                            Border.all(color: AppColors.pine.withOpacity(0.1)),
                      ),
                      child: const Icon(
                        Icons.calendar_today_rounded,
                        size: 20,
                        color: Color(0xFF0F1115),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Google Calendar',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMain,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: p.gcalConnected
                                      ? AppColors.badgeOkBg
                                      : const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  p.gcalConnected
                                      ? 'Connected'
                                      : 'Not Connected',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: p.gcalConnected
                                        ? AppColors.badgeOkFg
                                        : const Color(0xFF7A808C),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            p.gcalConnected && p.gcalAccountEmail.isNotEmpty
                                ? p.gcalAccountEmail
                                : 'Tap Connect to sign in with Google',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFF3F4F6),
                        foregroundColor: AppColors.textMain,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                      onPressed: p.toggleGoogleCalendarConnection,
                      child: Text(
                        p.gcalConnected ? 'Disconnect' : 'Connect',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const Divider(color: Color(0xFFF3F4F6), height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      p.lastSyncedAt != null
                          ? 'Last synced: ${DateFormat('hh:mm a').format(p.lastSyncedAt!)}'
                          : 'Not synced yet',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMuted),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.pine,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                      onPressed: p.gcalConnected ? p.syncCalendarNow : null,
                      icon: const Icon(Icons.sync_rounded, size: 14),
                      label: const Text(
                        'Sync Now',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Sync Data Categories Card
          BotanicalCard(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Data to Sync',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMain,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          _FreqBtn(
                            'Live',
                            p.syncFrequency == SyncFrequency.realtime,
                            () => p.setSyncFrequency(SyncFrequency.realtime),
                          ),
                          _FreqBtn(
                            'Daily',
                            p.syncFrequency == SyncFrequency.daily,
                            () => p.setSyncFrequency(SyncFrequency.daily),
                          ),
                          _FreqBtn(
                            'Weekly',
                            p.syncFrequency == SyncFrequency.weekly,
                            () => p.setSyncFrequency(SyncFrequency.weekly),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SyncPrefRow(
                  title: 'Daily Sensor Summary',
                  subtitle: 'Temp, humidity, moisture, light & NPK',
                  value: p.syncSensorsPref,
                  onToggle: () => p.toggleSyncPref('sensors'),
                ),
                const Divider(color: Color(0xFFE5E7EB), height: 20),
                _SyncPrefRow(
                  title: 'Watering & NPK Schedule',
                  subtitle: 'Auto-irrigation & nutrient reminders',
                  value: p.syncWateringPref,
                  onToggle: () => p.toggleSyncPref('watering'),
                ),
                const Divider(color: Color(0xFFE5E7EB), height: 20),
                _SyncPrefRow(
                  title: 'Gemini AI Treatments',
                  subtitle: 'Disease follow-ups & spray alerts',
                  value: p.syncAiPref,
                  onToggle: () => p.toggleSyncPref('ai'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Mini Week Strip & Synced Events
          BotanicalCard(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('MMMM yyyy').format(p.selectedCalendarDate),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMain,
                      ),
                    ),
                    Text(
                      '$syncedCount/${p.calendarEvents.length} synced',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.emerald,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: weekDays.map((d) {
                    final active = _sameDay(d, p.selectedCalendarDate);
                    final hasEvent =
                        p.calendarEvents.any((e) => _sameDay(e.date, d));
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => p.selectCalendarDate(d),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.pine
                                : AppColors.sageSurface,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Text(
                                DateFormat('E').format(d),
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w500,
                                  color: active
                                      ? const Color(0xFFE2EEFF)
                                      : AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${d.day}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: active
                                      ? Colors.white
                                      : AppColors.textMain,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: hasEvent
                                      ? (active
                                          ? AppColors.emeraldLight
                                          : AppColors.emerald)
                                      : Colors.transparent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                ...displayEvents.map((ev) {
                  final dotColor = ev.category == CalendarEventCategory.sensors
                      ? AppColors.humFg
                      : ev.category == CalendarEventCategory.ai
                          ? AppColors.tempFg
                          : AppColors.emerald;
                  final isSynced = p.gcalConnected && ev.synced;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.sageSurface,
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: AppColors.pine.withOpacity(0.06)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          margin: const EdgeInsets.only(top: 5, right: 10),
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ev.title,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMain,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                ev.detail,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${DateFormat('MMM d').format(ev.date)} • ${ev.timeLabel}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isSynced
                                ? AppColors.badgeOkBg
                                : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isSynced ? 'Synced' : 'Pending',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: isSynced
                                  ? AppColors.badgeOkFg
                                  : const Color(0xFF7A808C),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FreqBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FreqBtn(this.label, this.active, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? AppColors.pine : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : const Color(0xFF7A808C),
          ),
        ),
      ),
    );
  }
}

class _SyncPrefRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final VoidCallback onToggle;

  const _SyncPrefRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMain,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        EcoToggle(value: value, onChanged: onToggle),
      ],
    );
  }
}
