import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// The frosted-glass primitive that every FocusGuard surface is built from.
///
/// Layers, back to front:
///
/// 1. a soft drop shadow so the sheet floats above the blobs,
/// 2. a [BackdropFilter] blur (sigma 20 by default) plus a translucent white
///    fill (white @ 15%) — this is what makes it glass instead of a panel,
/// 3. a specular highlight that catches the top edge, and an inner shadow that
///    curls in from the edges,
/// 4. a 1px white hairline (white @ 35%) on the border,
/// 5. the content.
///
/// There is deliberately no opaque color anywhere in this widget.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppColors.glassRadius),
    ),
    this.blurSigma = AppColors.glassBlurSigma,
    this.fillColor = AppColors.glassFill,
    this.strokeColor = AppColors.glassStroke,
    this.strokeWidth = 1,
    this.specular = true,
    this.innerShadow = true,
    this.padding = EdgeInsets.zero,
    this.shadows = glassShadows,
    this.width,
    this.height,
    this.clipBehavior = Clip.antiAlias,
  });

  /// The default elevation of a glass sheet over the blob canvas.
  static const List<BoxShadow> glassShadows = <BoxShadow>[
    BoxShadow(
      color: Color(0x33000000),
      blurRadius: 32,
      spreadRadius: -8,
      offset: Offset(0, 16),
    ),
    BoxShadow(
      color: Color(0x14FFFFFF),
      blurRadius: 1,
      offset: Offset(0, 1),
    ),
  ];

  /// The content sitting on the glass.
  final Widget child;

  /// Shape of the sheet. Defaults to a 28px radius.
  final BorderRadius borderRadius;

  /// Backdrop blur sigma. Defaults to 20.
  final double blurSigma;

  /// Translucent fill painted over the blurred backdrop.
  final Color fillColor;

  /// Hairline color drawn on the edge of the sheet.
  final Color strokeColor;

  /// Hairline thickness.
  final double strokeWidth;

  /// Whether to paint the specular highlight on the top edge.
  final bool specular;

  /// Whether to paint the inner shadow.
  final bool innerShadow;

  /// Padding between the glass edge and [child].
  final EdgeInsetsGeometry padding;

  /// Shadow painted underneath the sheet.
  final List<BoxShadow> shadows;

  /// Optional fixed width.
  final double? width;

  /// Optional fixed height.
  final double? height;

  /// How the blurred backdrop is clipped to [borderRadius].
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: shadows,
        ),
        child: Stack(
          children: <Widget>[
            // 1. Backdrop blur + translucent tint.
            Positioned.fill(
              child: ClipRRect(
                borderRadius: borderRadius,
                clipBehavior: clipBehavior,
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: blurSigma,
                    sigmaY: blurSigma,
                  ),
                  child: ColoredBox(color: fillColor),
                ),
              ),
            ),
            // 2. Specular highlight + inner shadow.
            Positioned.fill(
              child: IgnorePointer(
                child: ClipRRect(
                  borderRadius: borderRadius,
                  clipBehavior: clipBehavior,
                  child: CustomPaint(
                    painter: GlassSurfacePainter(
                      borderRadius: borderRadius,
                      specular: specular,
                      innerShadow: innerShadow,
                    ),
                  ),
                ),
              ),
            ),
            // 3. The 1px hairline that defines the edge.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: borderRadius,
                    border: Border.all(color: strokeColor, width: strokeWidth),
                  ),
                ),
              ),
            ),
            // 4. Content.
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Paints the two light effects that sell the glass material: a specular
/// highlight along the top edge and an inner shadow around the inside rim.
class GlassSurfacePainter extends CustomPainter {
  const GlassSurfacePainter({
    required this.borderRadius,
    this.specular = true,
    this.innerShadow = true,
    this.highlightColor = AppColors.glassHighlight,
    this.innerShadowColor = AppColors.glassInnerShadow,
    this.innerShadowBlur = 14,
  });

  /// Shape the effects are clipped to.
  final BorderRadius borderRadius;

  /// Whether to paint the top-edge highlight.
  final bool specular;

  /// Whether to paint the inner shadow.
  final bool innerShadow;

  /// Color of the specular highlight.
  final Color highlightColor;

  /// Color of the inner shadow.
  final Color innerShadowColor;

  /// Blur of the inner shadow.
  final double innerShadowBlur;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final Rect rect = Offset.zero & size;
    final RRect shape = borderRadius.toRRect(rect);

    canvas.save();
    canvas.clipRRect(shape);

    if (specular) {
      _paintSpecular(canvas, size);
    }
    if (innerShadow) {
      _paintInnerShadow(canvas, shape);
    }

    canvas.restore();
  }

  /// A soft sheen falling away from the top edge, plus the bright catch light
  /// that sits exactly on it.
  void _paintSpecular(Canvas canvas, Size size) {
    final Rect sheenRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.55);
    canvas.drawRect(
      sheenRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            highlightColor.withValues(alpha: 0.22),
            highlightColor.withValues(alpha: 0),
          ],
        ).createShader(sheenRect),
    );

    final Rect edgeRect = Rect.fromLTWH(0, 0, size.width, 1.5);
    canvas.drawRect(
      edgeRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[
            highlightColor.withValues(alpha: 0),
            highlightColor.withValues(alpha: 0.9),
            highlightColor.withValues(alpha: 0.9),
            highlightColor.withValues(alpha: 0),
          ],
          stops: const <double>[0.0, 0.08, 0.92, 1.0],
        ).createShader(edgeRect),
    );
  }

  /// A blurred stroke just inside the edge reads as an inner shadow once the
  /// surface clips it.
  void _paintInnerShadow(Canvas canvas, RRect shape) {
    canvas.drawRRect(
      shape.deflate(0.5),
      Paint()
        ..color = innerShadowColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, innerShadowBlur),
    );
  }

  @override
  bool shouldRepaint(covariant GlassSurfacePainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.specular != specular ||
        oldDelegate.innerShadow != innerShadow ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.innerShadowColor != innerShadowColor ||
        oldDelegate.innerShadowBlur != innerShadowBlur;
  }
}
