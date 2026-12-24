import 'package:flutter/material.dart';

import '../data/profile_config.dart';
import 'app_colors.dart';

/// Presentation layer for [ProfileConfig]: the glyph, the tint and the one-line
/// description each profile card shows.
///
/// It lives in the theme layer so the data model stays free of Flutter
/// widgets, exactly like `AppCategoryStyle` does for the blocklist.
extension ProfileConfigStyle on ProfileConfig {
  /// Glyph on the profile badge.
  IconData get icon => switch (id) {
    'work' => Icons.work_rounded,
    'sleep' => Icons.bedtime_rounded,
    _ => Icons.school_rounded,
  };

  /// Tint of the profile badge and of its glow.
  Color get tint => switch (id) {
    'work' => AppColors.blobBlue,
    'sleep' => AppColors.blobPurple,
    _ => AppColors.blobIndigo,
  };

  /// One-line description under the profile name.
  String get tagline => switch (id) {
    'work' => 'Deep work, without the feed',
    'sleep' => 'Wind down instead of scrolling',
    _ => 'Lectures and notes, no TikTok',
  };
}
