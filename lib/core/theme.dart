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
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF475569);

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
  final textTheme = baseText.copyWith(
    headlineLarge: baseText.headlineLarge?.copyWith(fontSize: 28, fontWeight: FontWeight.w800, height: 1.2, letterSpacing: -0.6),
    headlineMedium: baseText.headlineMedium?.copyWith(fontSize: 23, fontWeight: FontWeight.w800, height: 1.25, letterSpacing: -0.4),
    titleLarge: baseText.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w800, height: 1.3, letterSpacing: -0.3),
    titleMedium: baseText.titleMedium?.copyWith(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.35, letterSpacing: -0.2),
    bodyLarge: baseText.bodyLarge?.copyWith(fontSize: 14.5, fontWeight: FontWeight.w500, height: 1.45, color: AppColors.textPrimary),
    bodyMedium: baseText.bodyMedium?.copyWith(fontSize: 13.5, fontWeight: FontWeight.w500, height: 1.45, color: AppColors.textPrimary),
    bodySmall: baseText.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w500, height: 1.4, color: AppColors.textMuted),
    labelLarge: baseText.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: -0.1),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: colorScheme,
    textTheme: textTheme,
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
      ),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.primary,
      selectionColor: AppColors.surfaceSoft,
      selectionHandleColor: AppColors.primary,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.focused)) return AppColors.surface;
        if (states.contains(WidgetState.error)) return AppColors.roseSoft;
        return AppColors.surfaceInput;
      }),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      prefixIconColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.error)) return AppColors.rose;
        if (states.contains(WidgetState.focused)) return AppColors.primary;
        return AppColors.textMuted;
      }),
      suffixIconColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.focused)) return AppColors.primary;
        return AppColors.textMuted;
      }),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.hairline, width: 1.2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.hairline, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.primary, width: 2.0),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.rose, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.rose, width: 2.0),
      ),
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5, fontWeight: FontWeight.w500),
      labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5, fontWeight: FontWeight.w600),
      floatingLabelStyle: const TextStyle(color: AppColors.primary, fontSize: 12.5, fontWeight: FontWeight.w800),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      constraints: BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppColors.surface,
      headerBackgroundColor: AppColors.primary,
      headerForegroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
        backgroundColor: AppColors.surfaceSoft,
        foregroundColor: AppColors.textPrimary,
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
        side: BorderSide.none,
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
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _GriyasoftPageTransitionsBuilder(),
        TargetPlatform.iOS: _GriyasoftPageTransitionsBuilder(),
        TargetPlatform.windows: _GriyasoftPageTransitionsBuilder(),
        TargetPlatform.macOS: _GriyasoftPageTransitionsBuilder(),
        TargetPlatform.linux: _GriyasoftPageTransitionsBuilder(),
      },
    ),
  );
}

class _GriyasoftPageTransitionsBuilder extends PageTransitionsBuilder {
  const _GriyasoftPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.05, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
