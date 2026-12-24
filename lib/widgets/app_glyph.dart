import 'package:flutter/material.dart';

import '../data/blocked_app.dart';
import '../theme/theme.dart';

/// The rounded, tinted badge that stands in for an app icon.
class AppGlyph extends StatelessWidget {
  const AppGlyph({super.key, required this.category, this.size = 44});

  /// Category that decides the glyph and the tint.
  final AppCategory category;

  /// Width and height of the badge.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(size * 0.3)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            category.tint.withValues(alpha: 0.9),
            category.tint.withValues(alpha: 0.35),
          ],
        ),
        border: Border.all(color: AppColors.glassStroke, width: 1),
      ),
      child: Icon(
        category.icon,
        size: size * 0.46,
        color: AppColors.textPrimary,
      ),
    );
  }
}
