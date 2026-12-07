import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color bgOuter = Color(0xFFECEEF2);
  static const Color bgScreen = Color(0xFFF6F7F9);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color pine = Color(0xFF0A0A0A);
  static const Color pineHover = Color(0xFF1F2227);
  static const Color emerald = Color(0xFF3B82F6);
  static const Color emeraldBright = Color(0xFF60A5FA);
  static const Color emeraldSoft = Color(0xFFE2EEFF);
  static const Color emeraldLight = Color(0xFFBFDBFE);
  static const Color sageTrack = Color(0xFFE5E7EB);
  static const Color sageSurface = Color(0xFFF3F4F6);
  static const Color pillBg = Color(0xFFF3F4F6);
  static const Color textMain = Color(0xFF0F1115);
  static const Color textMuted = Color(0xFF7A808C);
  static const Color textSubtle = Color(0xFFA3A9B5);

  // Semantic accents (matching reference badges & icons)
  static const Color tempBg = Color(0xFFF3F4F6);
  static const Color tempFg = Color(0xFF0A0A0A);
  static const Color humBg = Color(0xFFE2EEFF);
  static const Color humFg = Color(0xFF3B82F6);
  static const Color moistBg = Color(0xFFE6F7EE);
  static const Color moistFg = Color(0xFF16A34A);
  static const Color lightBg = Color(0xFFF3F4F6);
  static const Color lightFg = Color(0xFF0A0A0A);

  // Badges (In Transit blue, Completed green, Fragile red)
  static const Color badgeOkBg = Color(0xFFE6F7EE);
  static const Color badgeOkFg = Color(0xFF16A34A);
  static const Color badgeWarnBg = Color(0xFFE2EEFF);
  static const Color badgeWarnFg = Color(0xFF2563EB);
  static const Color badgeDangerBg = Color(0xFFFEECEC);
  static const Color badgeDangerFg = Color(0xFFEF4444);
  static const Color alertDot = Color(0xFFEF4444);
  static const Color liveDot = Color(0xFF16A34A);
}

class AppTheme {
  static ThemeData get lightTheme {
    final baseTextTheme = GoogleFonts.interTextTheme();
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.bgScreen,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.pine,
        primary: AppColors.pine,
        secondary: AppColors.emerald,
        surface: AppColors.cardBg,
      ),
      textTheme: baseTextTheme.apply(
        bodyColor: AppColors.textMain,
        displayColor: AppColors.textMain,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.pine,
        inactiveTrackColor: const Color(0xFFE5E7EB),
        thumbColor: Colors.white,
        overlayColor: AppColors.pine.withOpacity(0.12),
        trackHeight: 7,
        tickMarkShape: SliderTickMarkShape.noTickMark,
        activeTickMarkColor: Colors.transparent,
        inactiveTickMarkColor: Colors.transparent,
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 10,
          elevation: 3,
        ),
      ),
    );
  }
}
