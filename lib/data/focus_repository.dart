import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import 'blocked_app.dart';
import 'daily_stat.dart';
import 'profile_config.dart';
import 'seed_data.dart';

/// Reads and writes FocusGuard state in Hive.
///
/// Two boxes are used: one holds JSON payloads (the blocklist, the profiles and
/// the weekly history), the other holds the small scalar settings. Keeping the
/// payloads as JSON avoids generated type adapters, so there is no code
/// generation step in the build.
class FocusGuardRepository {
  FocusGuardRepository._(this._data, this._settings);

  /// Box holding the JSON payloads.
  static const String dataBoxName = 'focus_guard_data';

  /// Box holding the settings.
  static const String settingsBoxName = 'focus_guard_settings';

  static const String _blockedAppsKey = 'blocked_apps';
  static const String _profilesKey = 'profiles';
  static const String _historyKey = 'history';
  static const String _protectionKey = 'protection_enabled';
  static const String _strictModeKey = 'strict_mode';
  static const String _notificationsKey = 'notifications_enabled';
  static const String _digestKey = 'weekly_digest';
  static const String _sessionMinutesKey = 'focus_session_minutes';
  static const String _activeProfileKey = 'active_profile';
  static const String _emergencyUnlockKey = 'emergency_unlock';
  static const String _emergencyMinutesKey = 'emergency_unlock_minutes';
  static const String _autoStartKey = 'auto_start';
  static const String _uninstallPinKey = 'uninstall_pin';

  final Box<String> _data;
  final Box<dynamic> _settings;

  /// Opens (and on first launch creates) both Hive boxes.
  static Future<FocusGuardRepository> open() async {
    await Hive.initFlutter();
    final Box<String> data = await Hive.openBox<String>(dataBoxName);
    final Box<dynamic> settings = await Hive.openBox<dynamic>(settingsBoxName);
    return FocusGuardRepository._(data, settings);
  }

  // ---------------------------------------------------------------------------
  // Blocklist
  // ---------------------------------------------------------------------------

  /// The stored blocklist, or the seed list when nothing has been saved yet.
  List<BlockedApp> loadBlockedApps() => _decodeBlockedApps() ?? seedBlockedApps;

  Future<void> saveBlockedApps(List<BlockedApp> apps) {
    final String payload = jsonEncode(
      apps.map((BlockedApp app) => app.toJson()).toList(),
    );
    return _data.put(_blockedAppsKey, payload);
  }

  List<BlockedApp>? _decodeBlockedApps() {
    final String? raw = _data.get(_blockedAppsKey);
    if (raw == null) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) {
        return null;
      }
      final List<BlockedApp> apps = <BlockedApp>[];
      for (final Object? entry in decoded) {
        if (entry is Map<String, dynamic>) {
          apps.add(BlockedApp.fromJson(entry));
        }
      }
      return apps.isEmpty ? null : apps;
    } on FormatException {
      // Corrupt payload: fall back to the seeds.
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Profiles
  // ---------------------------------------------------------------------------

  /// The stored profiles, or the seeds when nothing has been saved yet.
  List<ProfileConfig> loadProfiles() => _decodeProfiles() ?? seedProfiles;

  Future<void> saveProfiles(List<ProfileConfig> profiles) {
    final String payload = jsonEncode(
      profiles.map((ProfileConfig profile) => profile.toJson()).toList(),
    );
    return _data.put(_profilesKey, payload);
  }

  List<ProfileConfig>? _decodeProfiles() {
    final String? raw = _data.get(_profilesKey);
    if (raw == null) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) {
        return null;
      }
      final List<ProfileConfig> profiles = <ProfileConfig>[];
      for (final Object? entry in decoded) {
        if (entry is Map<String, dynamic>) {
          profiles.add(ProfileConfig.fromJson(entry));
        }
      }
      return profiles.isEmpty ? null : profiles;
    } on FormatException {
      // Corrupt payload: fall back to the seeds.
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // History
  // ---------------------------------------------------------------------------

  /// The last seven days, oldest first and today last.
  ///
  /// Days that were never recorded are filled with zeros; a fresh install gets
  /// the sample week so the stats screen has something to show.
  List<DailyStat> loadHistory() {
    final Map<String, DailyStat> stored = _decodeHistory();
    final DateTime now = DateTime.now();
    final List<DailyStat> week = <DailyStat>[];

    for (int offset = 6; offset >= 0; offset--) {
      final DateTime day = DateTime(now.year, now.month, now.day - offset);
      final DailyStat? entry = stored[_dayKey(day)];
      if (entry != null) {
        week.add(entry);
      } else if (stored.isEmpty) {
        final int index = 6 - offset;
        week.add(
          DailyStat(
            date: day,
            blocks: seedBlocks[index],
            focusMinutes: seedFocusMinutes[index],
          ),
        );
      } else {
        week.add(DailyStat(date: day, blocks: 0, focusMinutes: 0));
      }
    }

    return week;
  }

  Future<void> saveHistory(List<DailyStat> history) {
    final String payload = jsonEncode(
      history.map((DailyStat stat) => stat.toJson()).toList(),
    );
    return _data.put(_historyKey, payload);
  }

  Map<String, DailyStat> _decodeHistory() {
    final Map<String, DailyStat> byDay = <String, DailyStat>{};
    final String? raw = _data.get(_historyKey);
    if (raw == null) {
      return byDay;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List<dynamic>) {
        for (final Object? entry in decoded) {
          if (entry is Map<String, dynamic>) {
            final DailyStat stat = DailyStat.fromJson(entry);
            byDay[_dayKey(stat.date)] = stat;
          }
        }
      }
    } on FormatException {
      // Corrupt payload: start the week over.
      byDay.clear();
    }
    return byDay;
  }

  static String _dayKey(DateTime date) =>
      '${date.year}-${date.month}-${date.day}';

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------

  bool loadProtectionEnabled() => _readBool(_protectionKey, true);

  Future<void> saveProtectionEnabled(bool value) =>
      _settings.put(_protectionKey, value);

  bool loadStrictMode() => _readBool(_strictModeKey, false);

  Future<void> saveStrictMode(bool value) => _settings.put(_strictModeKey, value);

  bool loadNotificationsEnabled() => _readBool(_notificationsKey, true);

  Future<void> saveNotificationsEnabled(bool value) =>
      _settings.put(_notificationsKey, value);

  bool loadWeeklyDigest() => _readBool(_digestKey, true);

  Future<void> saveWeeklyDigest(bool value) => _settings.put(_digestKey, value);

  /// Length of the Pomodoro focus half; 50 minutes out of the box.
  int loadSessionMinutes() {
    final Object? stored = _settings.get(_sessionMinutesKey);
    return stored is int ? stored : 50;
  }

  Future<void> saveSessionMinutes(int minutes) =>
      _settings.put(_sessionMinutesKey, minutes);

  String loadActiveProfileId() {
    final Object? stored = _settings.get(_activeProfileKey);
    return stored is String && stored.isNotEmpty ? stored : seedActiveProfileId;
  }

  Future<void> saveActiveProfileId(String id) =>
      _settings.put(_activeProfileKey, id);

  bool loadEmergencyUnlock() => _readBool(_emergencyUnlockKey, false);

  Future<void> saveEmergencyUnlock(bool value) =>
      _settings.put(_emergencyUnlockKey, value);

  /// Seconds the emergency unlock makes the user wait, as minutes.
  int loadEmergencyUnlockMinutes() {
    final Object? stored = _settings.get(_emergencyMinutesKey);
    return stored is int && stored > 0 ? stored : 2;
  }

  Future<void> saveEmergencyUnlockMinutes(int minutes) =>
      _settings.put(_emergencyMinutesKey, minutes);

  bool loadAutoStart() => _readBool(_autoStartKey, false);

  Future<void> saveAutoStart(bool value) => _settings.put(_autoStartKey, value);

  /// The stored (encoded) uninstall PIN, or null when none has been set.
  String? loadUninstallPin() {
    final Object? stored = _settings.get(_uninstallPinKey);
    return stored is String && stored.isNotEmpty ? stored : null;
  }

  Future<void> saveUninstallPin(String? encodedPin) => encodedPin == null
      ? _settings.delete(_uninstallPinKey)
      : _settings.put(_uninstallPinKey, encodedPin);

  bool _readBool(String key, bool fallback) {
    final Object? stored = _settings.get(key);
    return stored is bool ? stored : fallback;
  }

  /// Wipes both boxes.
  Future<void> clearAll() async {
    await _data.clear();
    await _settings.clear();
  }
}
