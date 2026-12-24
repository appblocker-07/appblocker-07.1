import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/blocked_app.dart';
import '../data/daily_stat.dart';
import '../data/focus_repository.dart';
import '../data/profile_config.dart';
import '../data/seed_data.dart';

/// The single source of truth for FocusGuard: the blocklist, the three focus
/// profiles, the last seven days of history and the user's settings.
///
/// Every mutation is persisted through [FocusGuardRepository] and announced
/// with [notifyListeners], so anything reading through `AppScope.of(context)`
/// rebuilds on change.
class AppState extends ChangeNotifier {
  AppState(this._repository) {
    _load();
  }

  final FocusGuardRepository _repository;

  final List<BlockedApp> _blockedApps = <BlockedApp>[];
  final List<ProfileConfig> _profiles = <ProfileConfig>[];
  final List<DailyStat> _history = <DailyStat>[];

  bool _protectionEnabled = true;
  bool _strictMode = false;
  bool _emergencyUnlock = false;
  int _emergencyUnlockMinutes = 2;
  bool _autoStart = false;
  bool _notificationsEnabled = true;
  bool _weeklyDigest = true;
  int _sessionMinutes = 50;
  String _activeProfileId = seedActiveProfileId;
  String? _pin;

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  /// Every blocklist entry, in the order the user added them.
  List<BlockedApp> get blockedApps => List<BlockedApp>.unmodifiable(_blockedApps);

  /// The last seven days, oldest first.
  List<DailyStat> get history => List<DailyStat>.unmodifiable(_history);

  /// Study, Work and Sleep, in display order.
  List<ProfileConfig> get profiles => List<ProfileConfig>.unmodifiable(_profiles);

  /// The profile Focus is currently running under.
  ProfileConfig get activeProfile => _profiles.firstWhere(
    (ProfileConfig profile) => profile.id == _activeProfileId,
    orElse: () => _profiles.first,
  );

  String get activeProfileId => activeProfile.id;

  /// The blocked apps the [activeProfile] applies.
  List<BlockedApp> get activeProfileApps => appsIn(activeProfile);

  bool get protectionEnabled => _protectionEnabled;
  bool get strictMode => _strictMode;
  bool get emergencyUnlock => _emergencyUnlock;

  /// How long the emergency unlock on a blocked app makes the user wait.
  int get emergencyUnlockMinutes => _emergencyUnlockMinutes;
  bool get autoStart => _autoStart;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get weeklyDigest => _weeklyDigest;

  /// Whether an uninstall PIN has been saved.
  bool get hasPin => _pin != null;

  /// Default length of a focus session, in minutes.
  int get sessionMinutes => _sessionMinutes;

  /// How many entries are actually blocking right now.
  int get activeAppCount =>
      _blockedApps.where((BlockedApp app) => app.enabled).length;

  /// The blocked apps [profile] applies, in blocklist order.
  List<BlockedApp> appsIn([ProfileConfig? profile]) {
    final ProfileConfig target = profile ?? activeProfile;
    return _blockedApps
        .where((BlockedApp app) => target.blocks(app.id))
        .toList(growable: false);
  }

  int get blockedToday => _history.isEmpty ? 0 : _history.last.blocks;

  int get focusMinutesToday =>
      _history.isEmpty ? 0 : _history.last.focusMinutes;

  int get blockedThisWeek => _history.fold<int>(
    0,
    (int sum, DailyStat stat) => sum + stat.blocks,
  );

  int get focusMinutesThisWeek => _history.fold<int>(
    0,
    (int sum, DailyStat stat) => sum + stat.focusMinutes,
  );

  int get averageBlocksPerDay =>
      _history.isEmpty ? 0 : (blockedThisWeek / _history.length).round();

  int get bestDayBlocks => _history.fold<int>(
    0,
    (int best, DailyStat stat) => stat.blocks > best ? stat.blocks : best,
  );

  /// Consecutive days, counting back from today, with at least one block.
  int get streakDays {
    int streak = 0;
    for (int index = _history.length - 1; index >= 0; index--) {
      if (_history[index].blocks == 0) {
        break;
      }
      streak += 1;
    }
    return streak;
  }

  /// The three most-blocked apps, for the home screen summary.
  List<BlockedApp> get topBlockedApps {
    final List<BlockedApp> sorted = List<BlockedApp>.of(_blockedApps)
      ..sort(
        (BlockedApp a, BlockedApp b) => b.blockedCount.compareTo(a.blockedCount),
      );
    return sorted.take(3).toList();
  }

  /// Blocked opens per category, largest first.
  List<MapEntry<AppCategory, int>> get categoryBreakdown {
    final Map<AppCategory, int> totals = <AppCategory, int>{};
    for (final BlockedApp app in _blockedApps) {
      totals.update(
        app.category,
        (int value) => value + app.blockedCount,
        ifAbsent: () => app.blockedCount,
      );
    }
    final List<MapEntry<AppCategory, int>> entries = totals.entries.toList()
      ..sort(
        (MapEntry<AppCategory, int> a, MapEntry<AppCategory, int> b) =>
            b.value.compareTo(a.value),
      );
    return entries;
  }

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------

  void setProtectionEnabled(bool value) {
    if (_protectionEnabled == value) {
      return;
    }
    _protectionEnabled = value;
    _repository.saveProtectionEnabled(value);
    notifyListeners();
  }

  void setStrictMode(bool value) {
    if (_strictMode == value) {
      return;
    }
    _strictMode = value;
    _repository.saveStrictMode(value);
    notifyListeners();
  }

  void setEmergencyUnlock(bool value) {
    if (_emergencyUnlock == value) {
      return;
    }
    _emergencyUnlock = value;
    _repository.saveEmergencyUnlock(value);
    notifyListeners();
  }

  /// The emergency delay, kept between 1 and 15 minutes.
  void setEmergencyUnlockMinutes(int minutes) {
    final int clamped = minutes < 1 ? 1 : (minutes > 15 ? 15 : minutes);
    if (_emergencyUnlockMinutes == clamped) {
      return;
    }
    _emergencyUnlockMinutes = clamped;
    _repository.saveEmergencyUnlockMinutes(clamped);
    notifyListeners();
  }

  void setAutoStart(bool value) {
    if (_autoStart == value) {
      return;
    }
    _autoStart = value;
    _repository.saveAutoStart(value);
    notifyListeners();
  }

  /// Saves (or with null, clears) the uninstall PIN.
  ///
  /// The PIN is base64-encoded before it reaches Hive so it is not sitting in
  /// the box as readable text. That is obfuscation, not encryption — a real
  /// device build should keep it in the platform keystore.
  void setPin(String? pin) {
    final String? cleaned = pin == null || pin.isEmpty ? null : pin;
    if (_pin == cleaned) {
      return;
    }
    _pin = cleaned;
    _repository.saveUninstallPin(
      cleaned == null ? null : base64Encode(utf8.encode(cleaned)),
    );
    notifyListeners();
  }

  /// Whether [candidate] matches the saved PIN.
  bool verifyPin(String candidate) => _pin != null && _pin == candidate;

  void setNotificationsEnabled(bool value) {
    if (_notificationsEnabled == value) {
      return;
    }
    _notificationsEnabled = value;
    _repository.saveNotificationsEnabled(value);
    notifyListeners();
  }

  void setWeeklyDigest(bool value) {
    if (_weeklyDigest == value) {
      return;
    }
    _weeklyDigest = value;
    _repository.saveWeeklyDigest(value);
    notifyListeners();
  }

  void setSessionMinutes(int minutes) {
    if (_sessionMinutes == minutes) {
      return;
    }
    _sessionMinutes = minutes;
    _repository.saveSessionMinutes(minutes);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Profiles
  // ---------------------------------------------------------------------------

  void selectProfile(String id) {
    if (_activeProfileId == id ||
        !_profiles.any((ProfileConfig profile) => profile.id == id)) {
      return;
    }
    _activeProfileId = id;
    _repository.saveActiveProfileId(id);
    notifyListeners();
  }

  /// Adds [appId] to, or removes it from, the blocklist of [profileId].
  void toggleProfileApp(String profileId, String appId) {
    final int index = _profiles.indexWhere(
      (ProfileConfig profile) => profile.id == profileId,
    );
    if (index == -1) {
      return;
    }
    _profiles[index] = _profiles[index].toggleApp(appId);
    _repository.saveProfiles(_profiles);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Blocklist
  // ---------------------------------------------------------------------------

  void toggleApp(String id) {
    final int index = _blockedApps.indexWhere((BlockedApp app) => app.id == id);
    if (index == -1) {
      return;
    }
    _blockedApps[index] = _blockedApps[index].copyWith(
      enabled: !_blockedApps[index].enabled,
    );
    _persistBlocklist();
    notifyListeners();
  }

  void addBlockedApp(BlockedApp app) {
    _blockedApps.removeWhere((BlockedApp existing) => existing.id == app.id);
    _blockedApps.insert(0, app);

    // A new app joins the active profile so it is protected immediately.
    final int profileIndex = _profiles.indexWhere(
      (ProfileConfig profile) => profile.id == _activeProfileId,
    );
    if (profileIndex != -1 && !_profiles[profileIndex].blocks(app.id)) {
      _profiles[profileIndex] = _profiles[profileIndex].toggleApp(app.id);
      _repository.saveProfiles(_profiles);
    }

    _persistBlocklist();
    notifyListeners();
  }

  void removeBlockedApp(String id) {
    final int before = _blockedApps.length;
    _blockedApps.removeWhere((BlockedApp app) => app.id == id);
    if (_blockedApps.length == before) {
      return;
    }

    // Drop the id from every profile so no profile keeps a dangling entry.
    bool profilesChanged = false;
    for (int index = 0; index < _profiles.length; index++) {
      if (_profiles[index].blocks(id)) {
        final List<String> ids = List<String>.of(_profiles[index].appIds)
          ..remove(id);
        _profiles[index] = _profiles[index].copyWith(appIds: ids);
        profilesChanged = true;
      }
    }
    if (profilesChanged) {
      _repository.saveProfiles(_profiles);
    }

    _persistBlocklist();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Focus sessions
  // ---------------------------------------------------------------------------

  /// Logs a finished focus session against today.
  void recordFocusSession(int minutes) {
    if (_history.isEmpty || minutes <= 0) {
      return;
    }
    final DailyStat today = _history.last;
    _history[_history.length - 1] = today.copyWith(
      focusMinutes: today.focusMinutes + minutes,
    );
    _repository.saveHistory(_history);
    notifyListeners();
  }

  /// Wipes every box and reloads the seeded defaults.
  void resetData() {
    _repository.clearAll();
    _load();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  /// Decodes the stored PIN, tolerating a hand-edited or corrupt box.
  static String? _decodePin(String? stored) {
    if (stored == null) {
      return null;
    }
    try {
      final String pin = utf8.decode(base64Decode(stored), allowMalformed: true);
      return pin.isEmpty ? null : pin;
    } on FormatException {
      return null;
    }
  }

  void _persistBlocklist() {
    _repository.saveBlockedApps(_blockedApps);
  }

  void _load() {
    _blockedApps
      ..clear()
      ..addAll(_repository.loadBlockedApps());
    _profiles
      ..clear()
      ..addAll(_repository.loadProfiles());
    _history
      ..clear()
      ..addAll(_repository.loadHistory());

    _protectionEnabled = _repository.loadProtectionEnabled();
    _strictMode = _repository.loadStrictMode();
    _emergencyUnlock = _repository.loadEmergencyUnlock();
    _emergencyUnlockMinutes = _repository.loadEmergencyUnlockMinutes();
    _autoStart = _repository.loadAutoStart();
    _notificationsEnabled = _repository.loadNotificationsEnabled();
    _weeklyDigest = _repository.loadWeeklyDigest();
    _sessionMinutes = _repository.loadSessionMinutes();
    _activeProfileId = _repository.loadActiveProfileId();
    // A stored id that no longer matches a profile falls back to the first one.
    _activeProfileId = activeProfile.id;
    _pin = _decodePin(_repository.loadUninstallPin());

    // Make the seeded defaults durable on first run.
    _persistBlocklist();
    _repository.saveProfiles(_profiles);
    _repository.saveHistory(_history);
  }
}
