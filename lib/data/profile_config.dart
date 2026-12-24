import 'package:flutter/foundation.dart';

/// One focus mode — Study, Work or Sleep — with the blocklist it applies.
///
/// A profile only stores app ids; the apps themselves live in the shared
/// blocklist, so renaming or removing an app never duplicates it here.
@immutable
class ProfileConfig {
  const ProfileConfig({
    required this.id,
    required this.name,
    required this.appIds,
  });

  /// Rebuilds a profile from its JSON form.
  factory ProfileConfig.fromJson(Map<String, dynamic> json) {
    final Object? ids = json['appIds'];
    return ProfileConfig(
      id: json['id'] as String? ?? 'study',
      name: json['name'] as String? ?? 'Study',
      appIds: ids is List<dynamic>
          ? List<String>.unmodifiable(ids.whereType<String>())
          : const <String>[],
    );
  }

  /// Stable identifier: `study`, `work` or `sleep`.
  final String id;

  /// Name shown on the card and on the Home pills.
  final String name;

  /// Ids of the blocked apps this profile applies, in the order added.
  final List<String> appIds;

  /// How many apps this profile blocks.
  int get appCount => appIds.length;

  /// Whether [appId] is part of this profile's blocklist.
  bool blocks(String appId) => appIds.contains(appId);

  /// Copy with a different name or blocklist.
  ProfileConfig copyWith({String? name, List<String>? appIds}) {
    return ProfileConfig(
      id: id,
      name: name ?? this.name,
      appIds: appIds ?? this.appIds,
    );
  }

  /// Copy with [appId] added when absent, removed when present.
  ProfileConfig toggleApp(String appId) {
    final List<String> ids = List<String>.of(appIds);
    if (!ids.remove(appId)) {
      ids.add(appId);
    }
    return copyWith(appIds: ids);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'appIds': appIds,
  };
}
