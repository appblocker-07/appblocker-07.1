import 'package:flutter/material.dart';

import '../data/blocked_app.dart';
import 'app_colors.dart';

/// Presentation layer for [AppCategory]: the label, glyph and tint used by the
/// blocklist rows, the pickers and the stats breakdown.
extension AppCategoryStyle on AppCategory {
  /// Human-readable name.
  String get label => switch (this) {
    AppCategory.social => 'Social',
    AppCategory.video => 'Video',
    AppCategory.games => 'Games',
    AppCategory.news => 'News',
    AppCategory.messaging => 'Messaging',
    AppCategory.shopping => 'Shopping',
    AppCategory.other => 'Other',
  };

  /// Glyph shown inside the rounded app badge.
  IconData get icon => switch (this) {
    AppCategory.social => Icons.photo_camera_outlined,
    AppCategory.video => Icons.play_circle_fill_rounded,
    AppCategory.games => Icons.sports_esports_rounded,
    AppCategory.news => Icons.newspaper_rounded,
    AppCategory.messaging => Icons.chat_bubble_outline_rounded,
    AppCategory.shopping => Icons.shopping_bag_outlined,
    AppCategory.other => Icons.apps_rounded,
  };

  /// Tint of the badge gradient.
  Color get tint => switch (this) {
    AppCategory.social => AppColors.blobPink,
    AppCategory.video => AppColors.accent,
    AppCategory.games => AppColors.warning,
    AppCategory.news => AppColors.blobBlue,
    AppCategory.messaging => AppColors.success,
    AppCategory.shopping => AppColors.blobPurple,
    AppCategory.other => AppColors.blobIndigo,
  };
}
