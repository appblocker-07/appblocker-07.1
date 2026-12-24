import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The app's whole haptic vocabulary, in one place.
///
/// Android only on purpose: on Windows (and the web) there is nothing to buzz,
/// and calling into the platform channel there would be a no-op round trip at
/// best. Every call is fire-and-forget, so nothing waits on the platform.
abstract final class Haptics {
  static bool get _enabled =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// A light tap: glass buttons, toggles.
  static void tap() {
    if (_enabled) {
      HapticFeedback.lightImpact();
    }
  }

  /// A softer click: picking a pill, switching a tab.
  static void select() {
    if (_enabled) {
      HapticFeedback.selectionClick();
    }
  }

  /// A heavier thud: starting or stopping a session, a phase switch, a wall.
  static void impact() {
    if (_enabled) {
      HapticFeedback.mediumImpact();
    }
  }
}
