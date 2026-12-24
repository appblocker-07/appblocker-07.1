import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What Android currently allows FocusGuard to do.
///
/// `accessibility` and `usageAccess` are what the blocker needs to see the
/// foreground app, `overlay` is what lets it raise the glass wall, and
/// `notifications` is what keeps the foreground service visible.
@immutable
class BlockingPermissions {
  const BlockingPermissions({
    this.accessibility = false,
    this.usageAccess = false,
    this.overlay = false,
    this.notifications = false,
  });

  /// Reads the map the Android side returns from `checkPermissions`.
  factory BlockingPermissions.fromMap(Object? raw) {
    if (raw is! Map) {
      return const BlockingPermissions();
    }
    bool read(String key) => raw[key] == true;
    return BlockingPermissions(
      accessibility: read('accessibility'),
      usageAccess: read('usageAccess'),
      overlay: read('overlay'),
      notifications: read('notifications'),
    );
  }

  /// The accessibility service is enabled.
  final bool accessibility;

  /// Usage Access is granted, so the foreground app is readable.
  final bool usageAccess;

  /// "Display over other apps" is granted.
  final bool overlay;

  /// Notifications are allowed, so the blocker can run in the foreground.
  final bool notifications;

  /// How many of the four have been granted.
  int get grantedCount => <bool>[
    accessibility,
    usageAccess,
    overlay,
    notifications,
  ].where((bool granted) => granted).length;

  /// Total number of switches on the permission screen.
  static const int totalCount = 4;

  /// Whether the list can actually be enforced.
  bool get canBlock => accessibility && usageAccess && overlay;

  /// Whether everything, including the foreground notification, is allowed.
  bool get allGranted => grantedCount == totalCount;
}

/// The Dart side of the `focusguard/blocking` method channel.
///
/// Every call is a no-op (and resolves to a safe default) on iOS, desktop and
/// the web, so nothing in the UI has to know which platform it is on.
class BlockingBridge {
  const BlockingBridge._();

  /// Channel name; must match `BlockingChannel.CHANNEL_NAME` in Kotlin.
  static const MethodChannel channel = MethodChannel('focusguard/blocking');

  /// Whether native blocking exists on this platform.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Asks Android which permissions are currently granted.
  static Future<BlockingPermissions> checkPermissions() async {
    if (!isSupported) {
      return const BlockingPermissions();
    }
    try {
      final Object? result = await channel.invokeMethod<Object?>(
        'checkPermissions',
      );
      return BlockingPermissions.fromMap(result);
    } on PlatformException catch (_) {
      return const BlockingPermissions();
    } on MissingPluginException catch (_) {
      return const BlockingPermissions();
    }
  }

  /// Mirrors the Focus Mode switch, the effective package list and the
  /// emergency delay to Android.
  static Future<void> sync({
    required bool enabled,
    required List<String> packages,
    int emergencyWaitMinutes = 2,
  }) async {
    if (!isSupported) {
      return;
    }
    try {
      await channel.invokeMethod<void>('syncBlocking', <String, Object>{
        'enabled': enabled,
        'packages': packages,
        'emergencyWaitMinutes': emergencyWaitMinutes,
      });
    } on PlatformException catch (_) {
      // A refused sync must never take the UI down with it.
    } on MissingPluginException catch (_) {
      // Running without the Android host (widget tests, older builds).
    }
  }

  /// Opens the system list where the accessibility service is ticked.
  static Future<void> openAccessibilitySettings() =>
      _open('openAccessibilitySettings');

  /// Opens Settings › Usage Access.
  static Future<void> openUsageAccessSettings() =>
      _open('openUsageAccessSettings');

  /// Opens Settings › Display over other apps.
  static Future<void> openOverlaySettings() => _open('openOverlaySettings');

  /// Opens this app's notification settings.
  static Future<void> openNotificationSettings() =>
      _open('openNotificationSettings');

  static Future<void> _open(String method) async {
    if (!isSupported) {
      return;
    }
    try {
      await channel.invokeMethod<void>(method);
    } on PlatformException catch (_) {
      // Some OEMs hide the screen; the permission screen just stays as it is.
    } on MissingPluginException catch (_) {
      // No Android host.
    }
  }
}
