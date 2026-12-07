import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class BotanicalCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Gradient? gradient;

  const BotanicalCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 24,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? AppColors.cardBg : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: AppColors.pine.withOpacity(gradient == null ? 0.06 : 0.14),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.pine.withOpacity(0.08),
            blurRadius: 22,
            offset: const Offset(0, 10),
            spreadRadius: -10,
          ),
        ],
      ),
      child: child,
    );
  }
}
