import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/greenhouse_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/alerts_bottom_sheet.dart';
import '../widgets/care_insights_chart.dart';
import '../widgets/connection_settings_sheet.dart';
import '../widgets/npk_nutrients_card.dart';
import '../widgets/sensor_metric_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<GreenhouseProvider>();
    final s = p.sensors;
    final t = p.thresholds;
    final alerts = p.activeAlerts;

    final tempOk = s.temperature <= t.tempMax;
    final humOk = s.humidity <= t.humMax;
    final moistOk = s.moisture >= t.moistMin;
    final lightOk = s.lightLux >= t.lightMin;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Greeting Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF3F4F6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.eco_rounded,
                      color: AppColors.pine,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _greeting(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                      Row(
                        children: [
                          const Text(
                            'Greenhouse A',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMain,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => showConnectionSettingsSheet(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.emeraldSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: p.isEspOnline
                                          ? AppColors.liveDot
                                          : AppColors.alertDot,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    'ESP32',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.badgeOkFg,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => showAlertsBottomSheet(context, alerts),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.pine.withOpacity(0.06)),
                      ),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        size: 20,
                        color: AppColors.textMain,
                      ),
                    ),
                    if (alerts.isNotEmpty)
                      Positioned(
                        top: 8,
                        right: 9,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppColors.alertDot,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2x2 Primary Environmental Sensors Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.18,
            children: [
              SensorMetricCard(
                label: 'Temp',
                icon: Icons.thermostat_rounded,
                iconBg: AppColors.tempBg,
                iconColor: AppColors.tempFg,
                valueText: s.temperature.toStringAsFixed(1),
                unit: '°C',
                limitText: 'Limit ≤ ${t.tempMax.round()}°C',
                badgeText: tempOk ? 'Ideal' : 'High',
                badgeBg: tempOk ? AppColors.badgeOkBg : AppColors.badgeWarnBg,
                badgeFg: tempOk ? AppColors.badgeOkFg : AppColors.badgeWarnFg,
                progress: s.temperature / 40.0,
                barGradient: const [Color(0xFF0A0A0A), Color(0xFF27272A)],
              ),
              SensorMetricCard(
                label: 'Humidity',
                icon: Icons.water_drop_outlined,
                iconBg: AppColors.humBg,
                iconColor: AppColors.humFg,
                valueText: '${s.humidity.round()}',
                unit: '%',
                limitText: 'Limit ≤ ${t.humMax.round()}%',
                badgeText: humOk ? 'Ideal' : 'Humid',
                badgeBg: humOk ? AppColors.badgeOkBg : AppColors.badgeWarnBg,
                badgeFg: humOk ? AppColors.badgeOkFg : AppColors.badgeWarnFg,
                progress: s.humidity / 100.0,
                barGradient: const [Color(0xFF0A0A0A), Color(0xFF27272A)],
              ),
              SensorMetricCard(
                label: 'Moisture',
                icon: Icons.waves_rounded,
                iconBg: AppColors.moistBg,
                iconColor: AppColors.moistFg,
                valueText: '${s.moisture.round()}',
                unit: '%',
                limitText: 'Min ≥ ${t.moistMin.round()}%',
                badgeText: moistOk ? 'Good' : 'Dry',
                badgeBg:
                    moistOk ? AppColors.badgeOkBg : AppColors.badgeDangerBg,
                badgeFg:
                    moistOk ? AppColors.badgeOkFg : AppColors.badgeDangerFg,
                progress: s.moisture / 100.0,
                barGradient: const [Color(0xFF0A0A0A), Color(0xFF27272A)],
              ),
              SensorMetricCard(
                label: 'Light',
                icon: Icons.wb_sunny_outlined,
                iconBg: AppColors.lightBg,
                iconColor: AppColors.lightFg,
                valueText: '${(s.lightLux / 1000).toStringAsFixed(1)}k',
                unit: 'lux',
                limitText: 'Min ≥ ${(t.lightMin / 1000).round()}k lux',
                badgeText: lightOk ? 'Bright' : 'Low',
                badgeBg: lightOk ? AppColors.badgeOkBg : AppColors.badgeWarnBg,
                badgeFg: lightOk ? AppColors.badgeOkFg : AppColors.badgeWarnFg,
                progress: s.lightLux / 24000.0,
                barGradient: const [Color(0xFF0A0A0A), Color(0xFF27272A)],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // NPK Soil Nutrient Breakdown Card
          NpkNutrientsCard(
            sensors: s,
            thresholds: t,
            isBalanced: p.isNpkBalanced,
          ),
          const SizedBox(height: 14),

          // Care Insights Interactive Bar Chart
          CareInsightsChart(
            range: p.chartRange,
            metric: p.chartMetric,
            selectedIndex: p.selectedBarIndex,
            isLiveMode: p.isLiveMode,
            isEspOnline: p.isEspOnline,
            liveHistory: p.liveHistory,
            onRangeChanged: p.setChartRange,
            onMetricChanged: p.setChartMetric,
            onBarTapped: p.setSelectedBarIndex,
          ),
        ],
      ),
    );
  }
}
