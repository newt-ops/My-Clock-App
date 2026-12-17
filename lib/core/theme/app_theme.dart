import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AppColors {
  // Primary Apple accents
  static const Color lightPrimary = Color(0xFF007AFF);
  static const Color darkPrimary = Color(0xFF0A84FF);
  static const Color activeOrange = Color(0xFFFF9F0A);
  static const Color lightAmberIcon = Color(0xFFD97706);
  static const Color lightAmberSurface = Color(0xFFFFF3D6);
  static const Color appleGreen = Color(0xFF34C759);
  static const Color appleRed = Color(0xFFFF3B30);
  static const Color appleIndigo = Color(0xFF5E5CE6);
  static const Color appleTeal = Color(0xFF30B0C7);
  static const Color applePink = Color(0xFFFF375F);
  static const Color applePurple = Color(0xFFBF5AF2);

  // Light surfaces
  static const Color lightBackground = Color(0xFFF2F2F7);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFE5E5EA);
  static const Color lightTextPrimary = Color(0xFF1C1C1E);
  static const Color lightTextSecondary = Color(0x9E000000); // ~62% black
  static const Color lightSeparator = Color(0xFFC6C6C8);

  // Dark surfaces
  static const Color darkBackground = Color(0xFF000000);
  static const Color darkCard = Color(0xFF1C1C1E);
  static const Color darkElevated = Color(0xFF2C2C2E);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xADFFFFFF); // ~68% white
  static const Color darkSeparator = Color(0xFF38383A);

  static Color primary(BuildContext context) =>
      isDark(context) ? darkPrimary : lightPrimary;

  static Color background(BuildContext context) =>
      isDark(context) ? darkBackground : lightBackground;

  static Color card(BuildContext context) =>
      isDark(context) ? darkCard : lightCard;

  static Color elevated(BuildContext context) =>
      isDark(context) ? darkElevated : lightElevated;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? darkTextPrimary : lightTextPrimary;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? darkTextSecondary : lightTextSecondary;

  static Color separator(BuildContext context) =>
      isDark(context) ? darkSeparator : lightSeparator;

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
}

class AppTheme {
  static CupertinoThemeData cupertinoTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return CupertinoThemeData(
      brightness: brightness,
      primaryColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
      primaryContrastingColor: CupertinoColors.white,
      scaffoldBackgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      barBackgroundColor: isDark
          ? AppColors.darkBackground.withValues(alpha: 0.85)
          : AppColors.lightBackground.withValues(alpha: 0.85),
      textTheme: CupertinoTextThemeData(
        primaryColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
        textStyle: TextStyle(
          color:
              isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          fontSize: 17,
          letterSpacing: -0.2,
          decoration: TextDecoration.none,
        ),
        navLargeTitleTextStyle: TextStyle(
          color:
              isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          fontSize: 34,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
          decoration: TextDecoration.none,
        ),
        navTitleTextStyle: TextStyle(
          color:
              isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }

  static ThemeData materialTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final card = isDark ? AppColors.darkCard : AppColors.lightCard;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      cardColor: card,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: brightness,
        surface: card,
      ),
      cupertinoOverrideTheme: cupertinoTheme(brightness),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
    );
  }
}
