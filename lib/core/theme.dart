import 'package:flutter/material.dart';

/// Electric Blue + Acid Lime + Jet Black Sporty Editorial Tokens.
abstract final class AppColors {
  static const Color canvas = Color(0xFFF3F6FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFEAF2FF);
  static const Color surfaceInput = Color(0xFFF7F9FD);
  static const Color surfaceSecondary = Color(0xFFEBF0F7);
  static const Color hairline = Color(0xFFE2E8F2);

  // Signature Palette
  static const Color primary = Color(0xFF0A74FF);
  static const Color primaryDeep = Color(0xFF0055D4);
  static const Color primaryChip = Color(0xFF005EE0);
  static const Color primaryTile = Color(0xFF2183FF);
  static const Color primaryTrack = Color(0xFF3E94FF);
  static const Color primaryLight = Color(0xFF338DFF);
  static const Color lime = Color(0xFFC8FF3E);
  static const Color limeDeep = Color(0xFFB8F522);
  static const Color limeSoft = Color(0xFFECFFAD);
  static const Color limeDark = Color(0xFF7CA810);
  static const Color charcoal = Color(0xFF121316);
  static const Color charcoalSoft = Color(0xFF23262E);

  static const Color yellow = Color(0xFFC8FF3E);
  static const Color primaryBarMuted = Color(0xFF8AC0FF);
  static const Color textPrimary = Color(0xFF121316);
  static const Color textMuted = Color(0xFF637085);

  // Semantic Status Tokens
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldSoft = Color(0xFFECFDF5);
  static const Color amber = Color(0xFFD97706);
  static const Color amberSoft = Color(0xFFFFFBEB);
  static const Color rose = Color(0xFFE11D48);
  static const Color roseSoft = Color(0xFFFFF1F2);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0A74FF), Color(0xFF0A74FF)],
  );
}

abstract final class AppShadows {
  static const List<BoxShadow> softCard = [];
  static const List<BoxShadow> subtlePill = [];
  static const List<BoxShadow> floatingDock = [];
  static const List<BoxShadow> primaryGlow = [];
}

abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  static const double radiusSm = 12.0;
  static const double radiusMd = 18.0;
  static const double radiusLg = 24.0;
  static const double radiusXl = 28.0;

  static const double hairlineBorder = 1.0;
  static const double minTouchTarget = 44.0;
  static const double ctaHeight = 52.0;
  static const double maxContentWidth = 520.0;
}

ThemeData buildGriyasoftTheme() {
  const colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.surfaceSoft,
    onPrimaryContainer: AppColors.textPrimary,
    secondary: AppColors.lime,
    onSecondary: AppColors.charcoal,
    secondaryContainer: AppColors.surfaceSecondary,
    onSecondaryContainer: AppColors.textPrimary,
    error: AppColors.rose,
    onError: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textMuted,
    outline: AppColors.hairline,
    outlineVariant: AppColors.hairline,
  );

  final baseText = ThemeData.light().textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.canvas,
    dividerColor: AppColors.hairline,
    hoverColor: AppColors.surfaceSoft,
    focusColor: AppColors.surfaceSoft,
    highlightColor: AppColors.limeSoft,
    splashColor: AppColors.surfaceSoft,
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.hairline),
      ),
      textStyle: const TextStyle(color: AppColors.charcoal, fontSize: 13.5, fontWeight: FontWeight.w600),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(AppColors.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.hairline),
          ),
        ),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(AppColors.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.hairline),
          ),
        ),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: baseText.titleMedium?.copyWith(
        fontSize: 16.5,
        fontWeight: FontWeight.w800,
        color: Colors.white,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: const BorderSide(color: AppColors.hairline),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceInput,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md + 2),
      prefixIconColor: AppColors.textMuted,
      suffixIconColor: AppColors.textMuted,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.7),
      ),
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5, fontWeight: FontWeight.w500),
      labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppColors.surface,
      headerBackgroundColor: AppColors.primary,
      headerForegroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.charcoal,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.ctaHeight),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, letterSpacing: -0.2),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
        side: const BorderSide(color: AppColors.hairline),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.hairline,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: AppColors.charcoal,
      contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
