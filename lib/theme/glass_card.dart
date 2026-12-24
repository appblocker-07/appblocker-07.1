import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'glass_surface.dart';

/// A translucent card: white @ 15% over a 20px backdrop blur, a 1px white @
/// 35% border, a 28px radius, an inner shadow and a specular highlight on the
/// top edge.
///
/// Never use an opaque [Container] for a card — this widget is the only
/// allowed card fill in the design system.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.margin = EdgeInsets.zero,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppColors.glassRadius),
    ),
    this.blurSigma = AppColors.glassBlurSigma,
    this.fillColor = AppColors.glassFill,
    this.strokeColor = AppColors.glassStroke,
    this.strokeWidth = 1,
    this.glowColor,
    this.onTap,
    this.width,
    this.height,
  });

  /// Card content.
  final Widget child;

  /// Space between the glass edge and [child].
  final EdgeInsetsGeometry padding;

  /// Space around the card itself.
  final EdgeInsetsGeometry margin;

  /// Corner radius. Defaults to 28.
  final BorderRadius borderRadius;

  /// Backdrop blur sigma. Defaults to 20.
  final double blurSigma;

  /// Translucent fill. Defaults to white @ 15%.
  final Color fillColor;

  /// Hairline colour. Defaults to white @ 35%.
  final Color strokeColor;

  /// Hairline thickness. Defaults to 1px.
  final double strokeWidth;

  /// When set, a soft halo of this colour is painted under the card — used by
  /// the selected profile card for its blue glow.
  final Color? glowColor;

  /// Optional tap handler; when set the card becomes interactive.
  final VoidCallback? onTap;

  /// Optional fixed width.
  final double? width;

  /// Optional fixed height.
  final double? height;

  @override
  Widget build(BuildContext context) {
    final Color? glow = glowColor;

    Widget card = GlassSurface(
      width: width,
      height: height,
      borderRadius: borderRadius,
      blurSigma: blurSigma,
      fillColor: fillColor,
      strokeColor: strokeColor,
      strokeWidth: strokeWidth,
      shadows: glow == null
          ? GlassSurface.glassShadows
          : <BoxShadow>[
              BoxShadow(
                color: glow,
                blurRadius: 30,
                spreadRadius: -2,
                offset: const Offset(0, 10),
              ),
              ...GlassSurface.glassShadows,
            ],
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      card = Semantics(
        button: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: card,
          ),
        ),
      );
    }

    if (margin != EdgeInsets.zero) {
      card = Padding(padding: margin, child: card);
    }

    return card;
  }
}
