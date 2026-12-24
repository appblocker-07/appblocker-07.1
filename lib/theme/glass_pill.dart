import 'package:flutter/widgets.dart';
import 'package:glass/glass.dart';

import '../utils/haptics.dart';
import 'app_colors.dart';

/// A small frosted pill built on the `glass` package's `asGlass()` extension.
///
/// Where [GlassCard] is a flat sheet of glass, this chip is a tiny lens: the
/// package bends the backdrop along the rim, so the pill picks up the color of
/// the blobs behind it. Selected pills additionally switch on the package's
/// Apple-style `LiquidGlass.regular` refraction preset.
class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.child,
    this.selected = false,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
  });

  /// Pill content.
  final Widget child;

  /// Whether the pill is in the selected state.
  final bool selected;

  /// Optional tap handler.
  final VoidCallback? onTap;

  /// Padding between the glass edge and [child].
  final EdgeInsetsGeometry padding;

  static const BorderRadius _pillRadius = BorderRadius.all(
    Radius.circular(100),
  );

  @override
  Widget build(BuildContext context) {
    Widget pill = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: _pillRadius,
        color: selected ? AppColors.accent.withValues(alpha: 0.26) : null,
        border: Border.all(
          color: selected ? AppColors.glassStroke : AppColors.textQuaternary,
          width: 1,
        ),
      ),
      child: child,
    ).asGlass(
      blurX: 18,
      blurY: 18,
      tintColor: AppColors.glassHighlight,
      clipBorderRadius: _pillRadius,
      liquid: selected ? LiquidGlass.regular : null,
    );

    if (onTap != null) {
      pill = Semantics(
        button: true,
        selected: selected,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Haptics.select();
              onTap?.call();
            },
            child: pill,
          ),
        ),
      );
    }

    return pill;
  }
}
