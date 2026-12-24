import 'package:flutter/foundation.dart';

/// The kind of app a blocklist entry represents.
///
/// The category only drives presentation (icon, tint, label) — see
/// `AppCategoryStyle` in `lib/theme/category_style.dart`.
enum AppCategory { social, video, games, news, messaging, shopping, other }

/// A single entry in the blocklist.
@immutable
class BlockedApp {
  const BlockedApp({
    required this.id,
    required this.name,
    required this.category,
    this.enabled = true,
    this.blockedCount = 0,
    this.packageName = '',
    this.windowsExecutable = '',
  });

  /// Rebuilds an entry from its JSON form.
  factory BlockedApp.fromJson(Map<String, dynamic> json) {
    final Object? category = json['category'];
    return BlockedApp(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Unknown app',
      category: AppCategory.values.firstWhere(
        (AppCategory value) => value.name == category,
        orElse: () => AppCategory.other,
      ),
      enabled: json['enabled'] as bool? ?? true,
      blockedCount: (json['blockedCount'] as num?)?.toInt() ?? 0,
      packageName: json['packageName'] as String? ?? '',
      windowsExecutable: json['windowsExecutable'] as String? ?? '',
    );
  }

  /// Stable identifier (the app slug).
  final String id;

  /// Display name.
  final String name;

  /// Category used for the icon and tint.
  final AppCategory category;

  /// Whether this entry is currently being blocked.
  final bool enabled;

  /// How many opens have been blocked so far.
  final int blockedCount;

  /// Android package this entry stands for (for example `com.instagram.android`).
  ///
  /// Empty for entries the user invented a name for without a package, in which
  /// case the native blocker simply has nothing to match against.
  final String packageName;

  /// Windows executable this entry stands for (for example `chrome.exe`).
  ///
  /// Empty when the app has no desktop build, in which case the Windows
  /// helper simply has nothing to match against.
  final String windowsExecutable;

  /// Whether this entry can be enforced on Android.
  bool get isEnforceable => packageName.isNotEmpty;

  /// Whether this entry can be enforced on Windows.
  bool get isEnforceableOnWindows => windowsExecutable.isNotEmpty;

  /// Copy with a different toggle state, block count or native target.
  BlockedApp copyWith({
    bool? enabled,
    int? blockedCount,
    String? packageName,
    String? windowsExecutable,
  }) {
    return BlockedApp(
      id: id,
      name: name,
      category: category,
      enabled: enabled ?? this.enabled,
      blockedCount: blockedCount ?? this.blockedCount,
      packageName: packageName ?? this.packageName,
      windowsExecutable: windowsExecutable ?? this.windowsExecutable,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'category': category.name,
    'enabled': enabled,
    'blockedCount': blockedCount,
    'packageName': packageName,
    'windowsExecutable': windowsExecutable,
  };
}
