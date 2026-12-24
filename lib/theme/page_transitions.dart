import 'package:flutter/material.dart';

/// A quiet fade with a small lift, used for every pushed route.
///
/// Material's default zoom/slide is the one thing in the app that does not read
/// as glass, so FocusGuard hands this builder to [PageTransitionsTheme] for
/// every platform: the outgoing page stays put and the new one fades in from
/// 3.5% below, which matches the way the glass cards themselves settle.
class GlassPageTransitionsBuilder extends PageTransitionsBuilder {
  const GlassPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final Animation<double> curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final Animation<Offset> offset = Tween<Offset>(
      begin: const Offset(0, 0.035),
      end: Offset.zero,
    ).animate(curved);

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(position: offset, child: child),
    );
  }
}
