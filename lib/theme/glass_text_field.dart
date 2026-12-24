import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_typography.dart';
import 'glass_surface.dart';

/// A single-line text field cut from the same glass as everything else.
///
/// The blur, the translucent fill and the 1px hairline come from
/// [GlassSurface]; the [TextField] inside is completely bare (`InputBorder.none`)
/// so no Material underline or filled box ever shows through. While the field
/// has focus the hairline warms up to the accent, which is the only visual
/// feedback needed.
class GlassTextField extends StatefulWidget {
  const GlassTextField({
    super.key,
    this.controller,
    this.hintText,
    this.prefixIcon,
    this.trailing,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.obscureText = false,
    this.maxLength,
    this.inputFormatters,
    this.autofocus = false,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
  });

  /// Controller for the text. The field also works uncontrolled.
  final TextEditingController? controller;

  /// Placeholder shown while the field is empty.
  final String? hintText;

  /// Optional leading glyph.
  final IconData? prefixIcon;

  /// Optional widget pinned to the trailing edge (a clear or reveal button).
  final Widget? trailing;

  /// Keyboard type; defaults to text.
  final TextInputType? keyboardType;

  /// Action button on the keyboard.
  final TextInputAction? textInputAction;

  /// How typed words are capitalised.
  final TextCapitalization textCapitalization;

  /// Whether the text is hidden (PINs).
  final bool obscureText;

  /// Maximum character count, enforced with a formatter.
  final int? maxLength;

  /// Extra formatters, applied before the [maxLength] limit.
  final List<TextInputFormatter>? inputFormatters;

  /// Whether the field grabs focus when it appears.
  final bool autofocus;

  /// Whether the field accepts input.
  final bool enabled;

  /// Called on every edit.
  final ValueChanged<String>? onChanged;

  /// Called when the keyboard action is pressed.
  final ValueChanged<String>? onSubmitted;

  @override
  State<GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends State<GlassTextField> {
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted || _focused == _focusNode.hasFocus) {
      return;
    }
    setState(() => _focused = _focusNode.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    final Widget? trailing = widget.trailing;
    final int? maxLength = widget.maxLength;

    return GlassSurface(
      borderRadius: const BorderRadius.all(Radius.circular(20)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      strokeColor: _focused
          ? AppColors.accentBright.withValues(alpha: 0.8)
          : AppColors.glassStroke,
      child: Row(
        children: <Widget>[
          if (widget.prefixIcon != null) ...<Widget>[
            Icon(
              widget.prefixIcon,
              size: 17,
              color: _focused
                  ? AppColors.textPrimary
                  : AppColors.textTertiary,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              enabled: widget.enabled,
              autofocus: widget.autofocus,
              obscureText: widget.obscureText,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              textCapitalization: widget.textCapitalization,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              style: AppTypography.body.copyWith(color: AppColors.textPrimary),
              cursorColor: AppColors.accentBright,
              inputFormatters: <TextInputFormatter>[
                ...?widget.inputFormatters,
                if (maxLength != null)
                  LengthLimitingTextInputFormatter(maxLength),
              ],
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: widget.hintText,
                hintStyle: AppTypography.body.copyWith(
                  color: AppColors.textQuaternary,
                ),
                counterText: '',
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 10),
            trailing,
          ],
        ],
      ),
    );
  }
}
