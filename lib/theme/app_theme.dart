import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';
import 'page_transitions.dart';

/// The single Material theme FocusGuard runs on.
///
/// Backgrounds are transparent on purpose: every screen paints the animated
/// blob canvas itself, and the glass sits on top of it.
abstract final class AppTheme {
  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      onPrimary: AppColors.textPrimary,
      secondary: AppColors.blobPink,
      onSecondary: AppColors.textPrimary,
      surface: Color(0xFF10142B),
      onSurface: AppColors.textPrimary,
      error: AppColors.danger,
      onError: AppColors.textPrimary,
    ),
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: Colors.transparent,
    textTheme: AppTypography.textTheme,
    primaryTextTheme: AppTypography.textTheme,
    iconTheme: const IconThemeData(color: AppColors.textPrimary),
    splashFactory: NoSplash.splashFactory,
    // The same fade-and-lift on every platform, so pushed screens (the
    // permission guide) match the glass instead of zooming like Material.
    pageTransitionsTheme: PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        for (final TargetPlatform platform in TargetPlatform.values)
          platform: const GlassPageTransitionsBuilder(),
      },
    ),
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    visualDensity: VisualDensity.standard,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
  );
}
