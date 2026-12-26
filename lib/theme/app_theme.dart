import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Figma Material 3 Blush/Mauve Variables
  static const surface = Color(0xFFFFF8FA);
  static const surfaceLowest = Color(0xFFFFFFFF);
  static const surfaceContainer = Color(0xFFF8EEF3);
  static const surfaceContainerHigh = Color(0xFFF3E6EE);
  static const primary = Color(0xFFFFE5F6);
  static const onPrimary = Color(0xFF5A1A4A);
  static const primaryStrong = Color(0xFF8E3A78);
  static const secondaryContainer = Color(0xFFF3D4E7);
  static const onSecondaryContainer = Color(0xFF2E1128);
  static const tertiaryContainer = Color(0xFFFFDBCB);
  static const onTertiaryContainer = Color(0xFF3A1406);
  static const onSurface = Color(0xFF1F1A1D);
  static const onSurfaceVariant = Color(0xFF51444C);
  static const outlineVariant = Color(0xFFDCCDD5);
  static const outline = Color(0xFF82737C);
  static const guestHeroTint = Color(0xFFFFEAF7);
  static const tableHeader = Color(0xFFE2D6DD);

  // Recruitment status semantic colors
  static const recruitmentClosedFill = Color(0xFFC62828);
  static const recruitmentClosedSoftBg = Color(0xFFFFEBEE);
  static const recruitmentClosedBorder = Color(0xFFEF5350);
  static const recruitmentClosedText = Color(0xFFB71C1C);
  static const recruitmentOpenFill = Color(0xFF15803D);
  static const recruitmentOpenSoftBg = Color(0xFFDCFCE7);
  static const recruitmentOpenBorder = Color(0xFF86EFAC);
  static const recruitmentOpenText = Color(0xFF166534);
}

const List<String> _appFontFallback = [
  'NanumGothic',
  'Noto Sans KR',
  'Apple SD Gothic Neo',
  'Malgun Gothic',
  'sans-serif',
];

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'NanumGothic',
    fontFamilyFallback: _appFontFallback,
    scaffoldBackgroundColor: AppColors.surface,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primaryStrong,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primary,
      onPrimaryContainer: AppColors.onPrimary,
      secondaryContainer: AppColors.secondaryContainer,
      onSecondaryContainer: AppColors.onSecondaryContainer,
      tertiaryContainer: AppColors.tertiaryContainer,
      onTertiaryContainer: AppColors.onTertiaryContainer,
      surface: AppColors.surfaceLowest,
      onSurface: AppColors.onSurface,
      onSurfaceVariant: AppColors.onSurfaceVariant,
      outline: AppColors.outline,
      outlineVariant: AppColors.outlineVariant,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        textStyle: const TextStyle(
          fontFamily: 'NanumGothic',
          fontFamilyFallback: _appFontFallback,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.onSurface,
        backgroundColor: AppColors.surfaceLowest,
        side: const BorderSide(color: AppColors.outlineVariant),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: const TextStyle(
          fontFamily: 'NanumGothic',
          fontFamilyFallback: _appFontFallback,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfaceLowest,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceContainer,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primaryStrong, width: 2),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.outlineVariant,
      thickness: 1,
      space: 1,
    ),
  );
}
