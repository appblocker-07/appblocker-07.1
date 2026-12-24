import 'package:cupertino_liquid_glass/cupertino_liquid_glass.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// One destination in a [GlassBottomNav].
class GlassNavDestination {
  const GlassNavDestination({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  /// Icon shown while the destination is not selected.
  final IconData icon;

  /// Icon shown while the destination is selected.
  final IconData activeIcon;

  /// Label under the icon.
  final String label;
}

/// A floating, pill-shaped tab bar made of liquid glass.
///
/// The body is a [CupertinoLiquidGlass] surface: the `cupertino_liquid_glass`
/// package blurs the backdrop, refracts it along the rim, and layers a
/// specular sheen on top. Inside, a glass selector slides between destinations
/// with a spring curve, stretching slightly as it settles.
class GlassBottomNav extends StatelessWidget {
  const GlassBottomNav({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelected,
    this.height = 62,
  });

  /// The destinations, in display order.
  final List<GlassNavDestination> destinations;

  /// Index of the selected destination.
  final int currentIndex;

  /// Called with the tapped destination index.
  final ValueChanged<int> onSelected;

  /// Height of the glass pill, excluding the safe-area inset.
  final double height;

  static const BorderRadius _pillRadius = BorderRadius.all(
    Radius.circular(34),
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(18, 0, 18, 14),
      child: SizedBox(
        width: double.infinity,
        child: CupertinoLiquidGlass(
          theme: LiquidGlassThemeData.dark(),
          blurSigma: 26,
          tintOpacity: 0.30,
          borderRadius: _pillRadius,
          borderWidth: 1,
          edgeLightColor: AppColors.glassStroke,
          edgeShadowColor: const Color(0x14000000),
          specularGradient: AppColors.specular,
          glowColor: AppColors.accent.withValues(alpha: 0.32),
          glowRadius: 34,
          refraction: 0.35,
          padding: const EdgeInsets.all(7),
          child: _NavPill(
            destinations: destinations,
            currentIndex: currentIndex,
            onSelected: onSelected,
            height: height,
          ),
        ),
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  const _NavPill({
    required this.destinations,
    required this.currentIndex,
    required this.onSelected,
    required this.height,
  });

  final List<GlassNavDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelected;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double itemWidth = constraints.maxWidth / destinations.length;

          return Stack(
            children: <Widget>[
              AnimatedPositioned(
                duration: const Duration(milliseconds: 460),
                curve: Curves.easeOutBack,
                left: itemWidth * currentIndex + 4,
                top: 4,
                width: itemWidth - 8,
                height: height - 8,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0x29FFFFFF),
                    borderRadius: BorderRadius.all(Radius.circular(30)),
                    border: Border.fromBorderSide(
                      BorderSide(color: AppColors.glassStroke),
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: Color(0x597C8CFF),
                        blurRadius: 20,
                        spreadRadius: -4,
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: Row(
                  children: <Widget>[
                    for (int index = 0; index < destinations.length; index++)
                      Expanded(
                        child: _NavItem(
                          destination: destinations[index],
                          selected: index == currentIndex,
                          onTap: () => onSelected(index),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final GlassNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: selected ? 1 : 0),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          builder: (BuildContext context, double value, Widget? child) {
            final Color color =
                Color.lerp(AppColors.textTertiary, AppColors.textPrimary, value) ??
                AppColors.textPrimary;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  selected ? destination.activeIcon : destination.icon,
                  size: 22,
                  color: color,
                ),
                const SizedBox(height: 3),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.navLabel.copyWith(color: color),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
