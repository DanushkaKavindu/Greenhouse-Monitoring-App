import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/sensor_data.dart';
import '../theme/app_theme.dart';
import 'botanical_card.dart';

class CareInsightsChart extends StatelessWidget {
  final String range;
  final String metric;
  final int selectedIndex;
  final bool isLiveMode;
  final bool isEspOnline;
  final List<SensorData> liveHistory;
  final ValueChanged<String> onRangeChanged;
  final ValueChanged<String> onMetricChanged;
  final ValueChanged<int> onBarTapped;

  const CareInsightsChart({
    super.key,
    required this.range,
    required this.metric,
    required this.selectedIndex,
    this.isLiveMode = false,
    this.isEspOnline = true,
    this.liveHistory = const <SensorData>[],
    required this.onRangeChanged,
    required this.onMetricChanged,
    required this.onBarTapped,
  });

  static const Map<String, Map<String, dynamic>> _datasets = {
    'moisture': {
      'title': 'Soil Moisture',
      'unit': '%',
      'max': 100.0,
      'day': {
        'labels': ['6AM', '8AM', '10AM', '12PM', '2PM', '4PM', '6PM', '8PM', '10PM'],
        'values': [42, 46, 54, 51, 58, 66, 72, 64, 59],
      },
      'week': {
        'labels': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        'values': [61, 65, 58, 68, 70, 72, 67],
      },
      'month': {
        'labels': ['W1', 'W2', 'W3', 'W4'],
        'values': [62, 66, 69, 72],
      },
    },
    'temp': {
      'title': 'Temperature',
      'unit': '°C',
      'max': 40.0,
      'day': {
        'labels': ['6AM', '8AM', '10AM', '12PM', '2PM', '4PM', '6PM', '8PM', '10PM'],
        'values': [21, 22, 24, 27, 29, 27, 25, 23, 22],
      },
      'week': {
        'labels': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        'values': [25, 26, 27, 25, 26, 25, 24],
      },
      'month': {
        'labels': ['W1', 'W2', 'W3', 'W4'],
        'values': [24, 25, 26, 25],
      },
    },
    'humidity': {
      'title': 'Humidity',
      'unit': '%',
      'max': 100.0,
      'day': {
        'labels': ['6AM', '8AM', '10AM', '12PM', '2PM', '4PM', '6PM', '8PM', '10PM'],
        'values': [68, 66, 62, 58, 56, 59, 61, 64, 67],
      },
      'week': {
        'labels': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        'values': [64, 62, 60, 63, 61, 61, 65],
      },
      'month': {
        'labels': ['W1', 'W2', 'W3', 'W4'],
        'values': [63, 61, 64, 61],
      },
    },
    'light': {
      'title': 'Light Intensity',
      'unit': 'k',
      'max': 25.0,
      'day': {
        'labels': ['6AM', '8AM', '10AM', '12PM', '2PM', '4PM', '6PM', '8PM', '10PM'],
        'values': [4, 9, 15, 21, 22, 17, 14, 7, 3],
      },
      'week': {
        'labels': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        'values': [15, 16, 14, 18, 17, 14, 15],
      },
      'month': {
        'labels': ['W1', 'W2', 'W3', 'W4'],
        'values': [14, 16, 15, 14],
      },
    },
  };

  int _extractMetricValue(SensorData d) {
    switch (metric) {
      case 'temp':
        return d.temperature.round();
      case 'humidity':
        return d.humidity.round();
      case 'light':
        return (d.lightLux / 1000.0).round();
      case 'moisture':
      default:
        return d.moisture.round();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = _datasets[metric]!;
    final maxVal = ds['max'] as double;
    final unit = ds['unit'] as String;

    final bool showLiveEmptyState = isLiveMode && liveHistory.isEmpty;

    late final List<String> labels;
    late final List<int> values;

    if (isLiveMode && liveHistory.isNotEmpty) {
      labels = liveHistory
          .map((d) => DateFormat('HH:mm').format(d.updatedAt))
          .toList();
      values = liveHistory.map(_extractMetricValue).toList();
    } else {
      final series = ds[range] as Map<String, dynamic>;
      labels = (series['labels'] as List).cast<String>();
      values = (series['values'] as List).cast<int>();
    }

    final safeIdx =
        values.isEmpty ? 0 : selectedIndex.clamp(0, values.length - 1);

    return BotanicalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: AppColors.emeraldSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.bar_chart_rounded,
                      size: 16,
                      color: AppColors.badgeOkFg,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    ds['title'] as String,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                  ),
                ],
              ),
              if (isLiveMode)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isEspOnline
                        ? AppColors.emeraldSoft
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isEspOnline ? 'Live Log' : 'Offline',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: isEspOnline
                          ? AppColors.badgeOkFg
                          : AppColors.textMuted,
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    children: [
                      _RangePill(
                          'Day', range == 'day', () => onRangeChanged('day')),
                      _RangePill(
                          'Week', range == 'week', () => onRangeChanged('week')),
                      _RangePill('Month', range == 'month',
                          () => onRangeChanged('month')),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _MetricChip('Moisture', metric == 'moisture',
                    () => onMetricChanged('moisture')),
                const SizedBox(width: 6),
                _MetricChip(
                    'Temp', metric == 'temp', () => onMetricChanged('temp')),
                const SizedBox(width: 6),
                _MetricChip('Humidity', metric == 'humidity',
                    () => onMetricChanged('humidity')),
                const SizedBox(width: 6),
                _MetricChip(
                    'Light', metric == 'light', () => onMetricChanged('light')),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (showLiveEmptyState)
            SizedBox(
              height: 144,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(
                      Icons.show_chart_rounded,
                      size: 32,
                      color: Color(0xFF9CA3AF),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'No Data',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMain,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Waiting for live ESP32 readings from Firebase RTDB.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 144,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(values.length, (idx) {
                  final val = values[idx];
                  final pct = (val / maxVal).clamp(0.16, 1.0);
                  final isSelected = idx == safeIdx;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onBarTapped(idx),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            height: 22,
                            child: isSelected
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.pine,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '$val$unit',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          const SizedBox(height: 4),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 280),
                                width: 15,
                                height: 94 * pct,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: isSelected
                                        ? const [
                                            AppColors.emerald,
                                            AppColors.pine
                                          ]
                                        : const [
                                            Color(0xFFE5E7EB),
                                            Color(0xFF0A0A0A)
                                          ],
                                  ),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(999),
                                    bottom: Radius.circular(5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            labels[idx],
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.pine
                                  : AppColors.textSubtle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

class _RangePill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _RangePill(this.label, this.active, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.pine : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : const Color(0xFF7A808C),
          ),
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _MetricChip(this.label, this.active, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.emeraldSoft : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: active ? AppColors.pine : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
