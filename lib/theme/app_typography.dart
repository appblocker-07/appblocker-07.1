import 'package:flutter/material.dart' show TextTheme;
import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Type scale for the FocusGuard design system.
///
/// The look is San Francisco: the system face on iOS/macOS, with the same
/// geometric fallbacks elsewhere, tight negative tracking on the large,
/// heavy headings, and generous line height for body copy.
abstract final class AppTypography {
  /// San Francisco first, then close relatives so Android and desktop keep the
  /// same tight, neutral feel.
  static const List<String> sfStack = <String>[
    'SF Pro Display',
    'SF Pro Text',
    '.SF Pro Display',
    '.SF UI Display',
    '.AppleSystemUIFont',
    'Inter',
    'Roboto',
  ];

  /// 40 / w800 — the big screen titles.
  static const TextStyle display = TextStyle(
    fontFamilyFallback: sfStack,
    fontSize: 40,
    height: 1.04,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.4,
    color: AppColors.textPrimary,
  );

  /// 30 / w700 — sheet and dialog titles.
  static const TextStyle title = TextStyle(
    fontFamilyFallback: sfStack,
    fontSize: 30,
    height: 1.1,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.9,
    color: AppColors.textPrimary,
  );

  /// 19 / w700 — card headings.
  static const TextStyle heading = TextStyle(
    fontFamilyFallback: sfStack,
    fontSize: 19,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );

  /// 15 / w400 — body copy.
  static const TextStyle body = TextStyle(
    fontFamilyFallback: sfStack,
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.1,
    color: AppColors.textSecondary,
  );

  /// 13 / w500 — secondary copy.
  static const TextStyle caption = TextStyle(
    fontFamilyFallback: sfStack,
    fontSize: 13,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.05,
    color: AppColors.textTertiary,
  );

  /// 11.5 / w600, wide tracking — the small uppercase kicker above a heading.
  static const TextStyle eyebrow = TextStyle(
    fontFamilyFallback: sfStack,
    fontSize: 11.5,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.7,
    color: AppColors.textTertiary,
  );

  /// 26 / w700 — big numbers inside cards.
  static const TextStyle metric = TextStyle(
    fontFamilyFallback: sfStack,
    fontSize: 26,
    height: 1.05,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.8,
    color: AppColors.textPrimary,
  );

  /// 16 / w600 — button labels.
  static const TextStyle button = TextStyle(
    fontFamilyFallback: sfStack,
    fontSize: 16,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );

  /// 10.5 / w600 — the labels under the tab bar icons.
  static const TextStyle navLabel = TextStyle(
    fontFamilyFallback: sfStack,
    fontSize: 10.5,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    color: AppColors.textTertiary,
  );

  /// The app-wide text theme. Material widgets (dialogs, text fields, snack
  /// bars) inherit these styles by default.
  static const TextTheme textTheme = TextTheme(
    displayLarge: display,
    displayMedium: title,
    headlineLarge: title,
    headlineMedium: heading,
    headlineSmall: heading,
    titleLarge: heading,
    titleMedium: button,
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: caption,
    labelLarge: button,
    labelMedium: caption,
    labelSmall: eyebrow,
  );
}
