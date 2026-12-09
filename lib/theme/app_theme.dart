import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const bgBase = Color(0xFFFAF9F7);
  static const surfaceRail = Color(0xFFF5F2F4);
  static const surfaceCard = Color(0xFFFFFFFF);
  static const adminBg = Color(0xFFF3F2F3);
  static const adminSidebar = Color(0xFF1E1A20);
  static const adminSidebarActive = Color(0xFF94A3B0);
  static const primary = Color(0xFFAC2550);
  static const secondaryContainer = Color(0xFFC1C7EF);
  static const onSecondaryContainer = Color(0xFF242941);
  static const softIndigo = Color(0xFFECEEFC);
  static const statusMintBg = Color(0xFFBCF7FF);
  static const statusMintText = Color(0xFF113B43);
  static const textPrimary = Color(0xFF1E1A20);
  static const textSecondary = Color(0xFF584F56);
  static const border = Color(0xFFE5E0E6);
  static const inputBorder = Color(0xFF8A7D87);
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Noto Sans KR',
    scaffoldBackgroundColor: AppColors.bgBase,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondaryContainer: AppColors.secondaryContainer,
      onSecondaryContainer: AppColors.onSecondaryContainer,
      surface: AppColors.surfaceCard,
      onSurface: AppColors.textPrimary,
      outline: AppColors.border,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: const TextStyle(
          fontFamily: 'Noto Sans KR',
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.surfaceCard,
        side: const BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: const TextStyle(
          fontFamily: 'Noto Sans KR',
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfaceCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceRail,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
  );
}
