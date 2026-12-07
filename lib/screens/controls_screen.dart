import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/actuator_state.dart';
import '../providers/greenhouse_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/botanical_card.dart';
import '../widgets/eco_toggle.dart';

class ControlsScreen extends StatefulWidget {
  const ControlsScreen({super.key});

  @override
  State<ControlsScreen> createState() => _ControlsScreenState();
}

class _ControlsScreenState extends State<ControlsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fanSpinCtrl;

  @override
  void initState() {
    super.initState();
    _fanSpinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _fanSpinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<GreenhouseProvider>();
    final isAuto = p.controlMode == ControlMode.auto;
    final t = p.thresholds;
    final a = p.actuators;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Controls & Limits',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                  ),
                  Text(
                    'Manual relays & ESP32 thresholds',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.pine,
                  backgroundColor: Colors.white,
                  side: BorderSide(color: AppColors.pine.withOpacity(0.12)),
                  shape: const StadiumBorder(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                ),
                onPressed: p.resetThresholds,
                child: const Text(
                  'Reset',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Auto / Manual Mode Switcher
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.pillBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ModeTab(
                    label: 'Auto Thresholds',
                    active: isAuto,
                    onTap: () => p.setControlMode(ControlMode.auto),
                  ),
                ),
                Expanded(
                  child: _ModeTab(
                    label: 'Manual Override',
                    active: !isAuto,
                    onTap: () => p.setControlMode(ControlMode.manual),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Actuator Relays
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Actuator Relays',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMain,
                ),
              ),
              Text(
                isAuto ? 'Auto-managed' : 'Manual control active',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          _RelayCard(
            iconWidget: const Icon(Icons.water_drop_rounded,
                size: 21, color: AppColors.moistFg),
            iconBg: AppColors.moistBg,
            title: 'Water Pump',
            subtitle: a.pump
                ? 'Running • ${isAuto ? 'Auto triggered' : 'Manual ON'}'
                : 'Standby • Triggers below ${t.moistMin.round()}% moisture',
            isOn: a.pump,
            onToggle: () => p.toggleActuator('pump'),
          ),
          const SizedBox(height: 10),

          _RelayCard(
            iconWidget: const Icon(Icons.wb_sunny_rounded,
                size: 21, color: AppColors.lightFg),
            iconBg: AppColors.lightBg,
            title: 'Grow Light',
            subtitle: a.growLight
                ? 'Illuminating • ${isAuto ? 'Auto triggered' : 'Manual ON'}'
                : 'Standby • Triggers below ${(t.lightMin / 1000).round()}k lux',
            isOn: a.growLight,
            onToggle: () => p.toggleActuator('light'),
          ),
          const SizedBox(height: 10),

          _RelayCard(
            iconWidget: a.fan
                ? RotationTransition(
                    turns: _fanSpinCtrl,
                    child: const _FanBladeIcon(size: 22, color: AppColors.humFg),
                  )
                : const _FanBladeIcon(size: 22, color: AppColors.humFg),
            iconBg: AppColors.humBg,
            title: 'Cooling Fan',
            subtitle: a.fan
                ? 'Cooling • ${isAuto ? 'Auto triggered' : 'Manual ON'}'
                : 'Standby • Triggers above ${t.tempMax.round()}°C',
            isOn: a.fan,
            onToggle: () => p.toggleActuator('fan'),
          ),
          const SizedBox(height: 16),

          // Threshold Configuration Card
          BotanicalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Threshold Settings',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMain,
                      ),
                    ),
                    Text(
                      p.hasUnsavedThresholds
                          ? 'Unsaved changes'
                          : 'Synced with ESP32',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: p.hasUnsavedThresholds
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: p.hasUnsavedThresholds
                            ? AppColors.badgeWarnFg
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _ThresholdSliderRow(
                  label: 'Max Temperature (Fan ON)',
                  badge: '${t.tempMax.round()} °C',
                  value: t.tempMax,
                  min: 18,
                  max: 38,
                  divisions: 20,
                  onChanged: (v) =>
                      p.updateThresholds(t.copyWith(tempMax: v.roundToDouble())),
                ),
                _ThresholdSliderRow(
                  label: 'Max Humidity Alert',
                  badge: '${t.humMax.round()} %',
                  value: t.humMax,
                  min: 45,
                  max: 90,
                  divisions: 45,
                  onChanged: (v) =>
                      p.updateThresholds(t.copyWith(humMax: v.roundToDouble())),
                ),
                _ThresholdSliderRow(
                  label: 'Min Soil Moisture (Pump ON)',
                  badge: '${t.moistMin.round()} %',
                  value: t.moistMin,
                  min: 25,
                  max: 85,
                  divisions: 60,
                  onChanged: (v) => p.updateThresholds(
                      t.copyWith(moistMin: v.roundToDouble())),
                ),
                _ThresholdSliderRow(
                  label: 'Min Light Intensity (Light ON)',
                  badge: '${t.lightMin.round()} lux',
                  value: t.lightMin,
                  min: 2000,
                  max: 24000,
                  divisions: 22,
                  onChanged: (v) => p.updateThresholds(
                      t.copyWith(lightMin: (v / 1000).round() * 1000.0)),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.pine,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: p.saveThresholdsToEsp32,
                    icon: const Icon(Icons.cloud_upload_outlined, size: 17),
                    label: Text(
                      p.hasUnsavedThresholds
                          ? 'Apply Thresholds to ESP32'
                          : 'Sync Thresholds to ESP32',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? AppColors.pine : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : const Color(0xFF7A808C),
          ),
        ),
      ),
    );
  }
}

class _RelayCard extends StatelessWidget {
  final Widget iconWidget;
  final Color iconBg;
  final String title;
  final String subtitle;
  final bool isOn;
  final VoidCallback onToggle;

  const _RelayCard({
    required this.iconWidget,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.isOn,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return BotanicalCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(child: iconWidget),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 2),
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
          EcoToggle(value: isOn, onChanged: onToggle),
        ],
      ),
    );
  }
}

class _ThresholdSliderRow extends StatelessWidget {
  final String label;
  final String badge;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  const _ThresholdSliderRow({
    required this.label,
    required this.badge,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textMain,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.emeraldSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.pine,
                ),
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _FanBladeIcon extends StatelessWidget {
  final double size;
  final Color color;

  const _FanBladeIcon({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _FanBladePainter(color: color),
    );
  }
}

class _FanBladePainter extends CustomPainter {
  final Color color;

  const _FanBladePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(cx, cy);
    for (int i = 0; i < 4; i++) {
      canvas.save();
      canvas.rotate(i * math.pi / 2);
      final blade = Path()
        ..moveTo(0, -r * 0.18)
        ..cubicTo(
          -r * 0.42,
          -r * 0.35,
          -r * 0.36,
          -r * 0.96,
          r * 0.08,
          -r * 0.96,
        )
        ..cubicTo(
          r * 0.44,
          -r * 0.96,
          r * 0.32,
          -r * 0.36,
          0,
          -r * 0.18,
        )
        ..close();
      canvas.drawPath(blade, paint);
      canvas.restore();
    }
    canvas.drawCircle(Offset.zero, r * 0.22, paint);
    canvas.drawCircle(
      Offset.zero,
      r * 0.09,
      Paint()..color = Colors.white,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FanBladePainter oldDelegate) =>
      oldDelegate.color != color;
}
