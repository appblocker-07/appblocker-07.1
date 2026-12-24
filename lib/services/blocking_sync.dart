import '../data/blocked_app.dart';
import '../state/app_state.dart';
import '../state/focus_controller.dart';
import 'blocking_bridge.dart';
import 'blocking_bridge_windows.dart';

/// Keeps the native blockers in step with the app.
///
/// Hive stays the single source of truth on the Dart side. Both native sides
/// run outside the Flutter isolate, so neither can open Hive; instead this
/// class pushes the *effective* blocklist — the enabled apps of the active
/// profile — whenever Focus Mode, the profile or the blocklist changes:
///
/// * Android gets package names over the `focusguard/blocking` channel, which
///   `FocusAccessibilityService` mirrors into SharedPreferences.
/// * Windows gets `.exe` names written to the helper's `state.json`.
///
/// Only one of the two is ever active, so the other call is a no-op.
class BlockingSync {
  BlockingSync({required AppState state, required FocusController focus})
    : _state = state,
      _focus = focus {
    _state.addListener(_push);
    _focus.active.addListener(_push);
    _focus.phase.addListener(_push);
    _push();
  }

  final AppState _state;
  final FocusController _focus;

  /// Whether a session is running under an enabled protection switch.
  ///
  /// The Pomodoro break half is explicitly *not* blocking: the whole point of
  /// the break is that the apps open again.
  bool get enabled =>
      _focus.isActive && _state.protectionEnabled && !_focus.isBreak;

  /// The packages the Android blocker should hold back right now.
  ///
  /// Only apps that are switched on in the blocklist *and* part of the active
  /// profile count, and only when they carry a real Android package.
  List<String> get packages {
    final Set<String> unique = <String>{
      for (final BlockedApp app in _state.activeProfileApps)
        if (app.enabled && app.isEnforceable) app.packageName,
    };
    final List<String> sorted = unique.toList()..sort();
    return sorted;
  }

  /// The executables the Windows helper should minimise right now.
  ///
  /// Same filter as [packages], plus the `.exe` suffix the helper compares
  /// against, so a user who types `chrome` is still blocked.
  List<String> get executables {
    final Set<String> unique = <String>{
      for (final BlockedApp app in _state.activeProfileApps)
        if (app.enabled && app.isEnforceableOnWindows)
          _normalizeExecutable(app.windowsExecutable),
    };
    final List<String> sorted = unique.toList()..sort();
    return sorted;
  }

  static String _normalizeExecutable(String value) {
    final String trimmed = value.trim().toLowerCase();
    const String suffix = '.exe';
    return trimmed.endsWith(suffix) ? trimmed : '$trimmed$suffix';
  }

  /// Pushes the current state by hand (used after a permission is granted).
  void refresh() => _push();

  /// Lets a blocked Windows app through for a while.
  Future<void> grantEmergencyUnlock(Duration grace) =>
      BlockingBridgeWindows.instance.grantEmergencyUnlock(grace);

  void _push() {
    BlockingBridge.sync(
      enabled: enabled,
      packages: packages,
      emergencyWaitMinutes: _state.emergencyUnlockMinutes,
    );
    BlockingBridgeWindows.instance.sync(enabled: enabled, executables: executables);
  }

  void dispose() {
    _state.removeListener(_push);
    _focus.active.removeListener(_push);
    _focus.phase.removeListener(_push);
    BlockingBridgeWindows.instance.dispose();
  }
}
