import 'package:flutter/widgets.dart';

import '../utils/haptics.dart';
import 'app_colors.dart';

/// A translucent pill switch that belongs to the glass system rather than to
/// Material: the track is glass, the knob is a solid white dot, and the accent
/// glow only appears while the switch is on.
class GlassToggle extends StatelessWidget {
  const GlassToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.width = 52,
    this.height = 30,
  });

  /// Current state of the switch.
  final bool value;

  /// Called with the new state when the switch is tapped.
  final ValueChanged<bool>? onChanged;

  /// Accessibility label announced for the switch.
  final String? semanticLabel;

  /// Width of the track.
  final double width;

  /// Height of the track.
  final double height;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onChanged != null;
    final double knobSize = height - 6;

    return Semantics(
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled
            ? () {
                Haptics.tap();
                onChanged?.call(!value);
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          width: width,
          height: height,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(100)),
            color: value
                ? AppColors.accent.withValues(alpha: 0.55)
                : const Color(0x1FFFFFFF),
            border: Border.all(color: AppColors.glassStroke, width: 1),
            boxShadow: value
                ? <BoxShadow>[
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.45),
                      blurRadius: 16,
                      spreadRadius: -2,
                    ),
                  ]
                : null,
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: knobSize,
              height: knobSize,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.textPrimary,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
