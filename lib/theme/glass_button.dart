import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../utils/haptics.dart';
import 'app_colors.dart';
import 'app_typography.dart';
import 'glass_surface.dart';

/// A glass button with a spring on press.
///
/// While a finger (or the pointer) is down the surface springs to 0.95 scale
/// and the fill picks up a little extra light; on release a [SpringSimulation]
/// carries it back to 1.0 with a small, natural overshoot.
class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    this.onPressed,
    this.label,
    this.icon,
    this.child,
    this.height = 56,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppColors.glassRadius),
    ),
    this.blurSigma = AppColors.glassBlurSigma,
    this.fillColor = AppColors.glassFill,
    this.pressedScale = 0.95,
    this.expand = true,
  }) : assert(
         label != null || child != null,
         'GlassButton needs a label or a child.',
       );

  /// Called on tap. When null the button is rendered disabled.
  final VoidCallback? onPressed;

  /// Convenience label; ignored when [child] is set.
  final String? label;

  /// Optional leading icon, drawn before [label].
  final IconData? icon;

  /// Custom content, taking precedence over [label] and [icon].
  final Widget? child;

  /// Height of the button.
  final double height;

  /// Horizontal padding inside the button.
  final EdgeInsetsGeometry padding;

  /// Corner radius. Defaults to 28.
  final BorderRadius borderRadius;

  /// Backdrop blur sigma. Defaults to 20.
  final double blurSigma;

  /// Translucent fill. Defaults to white @ 15%.
  final Color fillColor;

  /// Scale the button springs to while pressed. Defaults to 0.95.
  final double pressedScale;

  /// Whether the button stretches to the width of its parent.
  final bool expand;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton>
    with SingleTickerProviderStateMixin {
  /// A snappy, slightly under-damped spring: quick dip, tiny overshoot back.
  static const SpringDescription _spring = SpringDescription(
    mass: 1,
    stiffness: 520,
    damping: 18,
  );

  static const List<BoxShadow> _pressedShadows = <BoxShadow>[
    BoxShadow(
      color: Color(0x24000000),
      blurRadius: 18,
      spreadRadius: -6,
      offset: Offset(0, 6),
    ),
  ];

  late final AnimationController _scale = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );

  bool _pressed = false;
  bool _hovered = false;

  bool get _enabled => widget.onPressed != null;

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    _scale.animateWith(
      SpringSimulation(_spring, _scale.value, target, _scale.velocity),
    );
  }

  void _setPressed(bool pressed) {
    if (!_enabled || _pressed == pressed) {
      return;
    }
    setState(() => _pressed = pressed);
    _animateTo(pressed ? widget.pressedScale : 1);
    if (pressed) {
      Haptics.tap();
    }
  }

  Color _resolveFill() {
    if (!_enabled) {
      return AppColors.glassFill.withValues(alpha: 0.07);
    }
    if (_pressed) {
      return Color.alphaBlend(
        AppColors.glassHighlight.withValues(alpha: 0.12),
        widget.fillColor,
      );
    }
    if (_hovered) {
      return Color.alphaBlend(
        AppColors.glassHighlight.withValues(alpha: 0.06),
        widget.fillColor,
      );
    }
    return widget.fillColor;
  }

  Widget _buildLabel() {
    final String label = widget.label ?? '';
    if (widget.icon == null) {
      return Text(
        label,
        style: AppTypography.button,
        textAlign: TextAlign.center,
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(widget.icon, size: 20, color: AppColors.textPrimary),
        const SizedBox(width: 10),
        Text(label, style: AppTypography.button),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget content = widget.child ?? _buildLabel();

    final Widget button = ScaleTransition(
      scale: _scale,
      child: GlassSurface(
        borderRadius: widget.borderRadius,
        blurSigma: widget.blurSigma,
        fillColor: _resolveFill(),
        shadows: _pressed ? _pressedShadows : GlassSurface.glassShadows,
        child: SizedBox(
          height: widget.height,
          width: widget.expand ? double.infinity : null,
          child: Padding(
            padding: widget.padding,
            child: Center(child: content),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: MouseRegion(
        cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => _setPressed(true) : null,
          onTapUp: _enabled ? (_) => _setPressed(false) : null,
          onTapCancel: _enabled ? () => _setPressed(false) : null,
          onTap: widget.onPressed,
          child: Opacity(
            opacity: _enabled ? 1 : 0.5,
            child: button,
          ),
        ),
      ),
    );
  }
}
