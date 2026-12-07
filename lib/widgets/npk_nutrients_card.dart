import 'package:flutter/material.dart';
import '../models/sensor_data.dart';
import '../models/threshold_settings.dart';
import '../theme/app_theme.dart';
import 'botanical_card.dart';

class NpkNutrientsCard extends StatelessWidget {
  final SensorData sensors;
  final ThresholdSettings thresholds;
  final bool isBalanced;

  const NpkNutrientsCard({
    super.key,
    required this.sensors,
    required this.thresholds,
    required this.isBalanced,
  });

  @override
  Widget build(BuildContext context) {
    return BotanicalCard(
      child: Column(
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
                      color: Color(0xFFF3F4F6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.science_outlined,
                      size: 15,
                      color: AppColors.pine,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Soil NPK Nutrients',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMain,
                        ),
                      ),
                      Text(
                        'RS485 Soil Probe • mg/kg',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isBalanced
                      ? AppColors.badgeOkBg
                      : AppColors.badgeWarnBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isBalanced ? 'Balanced' : 'Low Alert',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isBalanced
                        ? AppColors.badgeOkFg
                        : AppColors.badgeWarnFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _NpkTile(
                  symbol: 'N',
                  name: 'Nitrogen',
                  value: sensors.nitrogen.round(),
                  minTarget: thresholds.nMin,
                  maxScale: 200,
                  barColor: const Color(0xFF0A0A0A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _NpkTile(
                  symbol: 'P',
                  name: 'Phosph.',
                  value: sensors.phosphorus.round(),
                  minTarget: thresholds.pMin,
                  maxScale: 100,
                  barColor: const Color(0xFF0A0A0A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _NpkTile(
                  symbol: 'K',
                  name: 'Potass.',
                  value: sensors.potassium.round(),
                  minTarget: thresholds.kMin,
                  maxScale: 260,
                  barColor: const Color(0xFF16A34A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NpkTile extends StatelessWidget {
  final String symbol;
  final String name;
  final int value;
  final int minTarget;
  final double maxScale;
  final Color barColor;

  const _NpkTile({
    required this.symbol,
    required this.name,
    required this.value,
    required this.minTarget,
    required this.maxScale,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (value / maxScale).clamp(0.1, 1.0);
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.sageSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.pine.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                symbol,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.pine,
                ),
              ),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textMain,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 6,
              width: double.infinity,
              color: const Color(0xFFE5E7EB),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: pct,
                child: Container(color: barColor),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Min $minTarget',
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
