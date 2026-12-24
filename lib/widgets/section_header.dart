import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// A small heading that introduces a group of glass cards.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action});

  /// Section title.
  final String title;

  /// Optional trailing widget, usually a small caption or a text button.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final Widget? trailing = action;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(title, style: AppTypography.heading)),
          if (trailing != null) trailing,
        ],
      ),
    );
  }
}
