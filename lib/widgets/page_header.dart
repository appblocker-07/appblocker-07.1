import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// The large title block that opens every screen: a small uppercase kicker, a
/// heavy display heading and an optional supporting line.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  /// Small uppercase kicker above the heading.
  final String eyebrow;

  /// The big heading.
  final String title;

  /// Optional supporting copy.
  final String? subtitle;

  /// Optional widget pinned to the trailing edge (an icon, a badge…).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final String? supporting = subtitle;
    final Widget heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(eyebrow.toUpperCase(), style: AppTypography.eyebrow),
        const SizedBox(height: 10),
        Text(title, style: AppTypography.display),
        if (supporting != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(supporting, style: AppTypography.body),
        ],
      ],
    );

    if (trailing == null) {
      return heading;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(child: heading),
        const SizedBox(width: 12),
        trailing!,
      ],
    );
  }
}
