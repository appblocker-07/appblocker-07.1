import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Snapshot of the Windows helper and the three switches around it.
@immutable
class WindowsBlockerStatus {
  const WindowsBlockerStatus({
    this.helperPath,
    this.running = false,
    this.elevated = false,
    this.autoStart = false,
    this.foreground,
  });

  /// Absolute path of `FocusGuardBlocker.exe`, or null when it is missing.
  final String? helperPath;

  /// Whether a heartbeat younger than five seconds was found.
  final bool running;

  /// Whether the helper reported an elevated token.
  final bool elevated;

  /// Whether the `HKCU\…\Run` entry exists.
  final bool autoStart;

  /// The executable the helper saw in front last time it wrote a heartbeat.
  final String? foreground;

  /// Whether the helper binary could be found at all.
  bool get helperFound => helperPath != null;

  /// Whether a blocked app would actually be minimised right now.
  bool get canBlock => helperFound && running;

  /// How many of the three permission rows are satisfied.
  int get grantedCount =>
      <bool>[elevated, running, autoStart].where((bool on) => on).length;

  /// Total number of rows the Windows permission screen shows.
  static const int totalCount = 3;

  /// Whether everything is in place.
  bool get allGranted => grantedCount == totalCount;
}

/// One `blocked` line the helper appended for Flutter.
@immutable
class WindowsBlockEvent {
  const WindowsBlockEvent({required this.executable, required this.at});

  /// Reads a single JSON line; anything that is not a block is ignored.
  static WindowsBlockEvent? tryParse(String line) {
    final Object? decoded;
    try {
      decoded = jsonDecode(line);
    } on FormatException catch (_) {
      return null;
    }
    if (decoded is! Map<String, dynamic>) {
      return null;
    }
    if (decoded['type'] != 'blocked') {
      return null;
    }
    final Object? exe = decoded['exe'];
    if (exe is! String || exe.isEmpty) {
      return null;
    }
    final Object? at = decoded['at'];
    final DateTime when = at is num
        ? DateTime.fromMillisecondsSinceEpoch(at.toInt())
        : DateTime.now();
    return WindowsBlockEvent(executable: exe, at: when);
  }

  /// The executable the helper minimised, for example `chrome.exe`.
  final String executable;

  /// When the helper saw it.
  final DateTime at;

  /// `chrome.exe` → `Chrome`, `WhatsApp.exe` → `WhatsApp`.
  String get displayName {
    const String suffix = '.exe';
    final String lower = executable.toLowerCase();
    final String name = lower.endsWith(suffix)
        ? executable.substring(0, executable.length - suffix.length)
        : executable;
    if (name.isEmpty) {
      return executable;
    }
    if (name.toLowerCase() != name) {
      return name;
    }
    return name[0].toUpperCase() + name.substring(1);
  }
}

/// The Dart half of the Windows blocker.
///
/// There is no plugin involved: the helper is a small .NET process that shares
/// three JSON files with the app (see `windows/blocker/README.md`), so Dart
/// only needs `dart:io` — no new packages, no sockets, no port to pick.
///
/// Every method is a no-op off Windows, so Android and the tests never touch
/// the file system through this class.
class BlockingBridgeWindows {
  BlockingBridgeWindows._();

  /// The one instance, because the bridge owns a poll timer and a stream.
  static final BlockingBridgeWindows instance = BlockingBridgeWindows._();

  /// Whether this build runs on Windows.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  static const String _helperName = 'FocusGuardBlocker.exe';
  static const String _runKey =
      r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';
  static const String _runValue = 'FocusGuardBlocker';
  static const Duration _freshness = Duration(seconds: 5);
  static const Duration _pollInterval = Duration(milliseconds: 500);
  static const Duration _eventHorizon = Duration(seconds: 30);
  static const Duration _launchCooldown = Duration(seconds: 15);

  final StreamController<WindowsBlockEvent> _events =
      StreamController<WindowsBlockEvent>.broadcast();

  /// Whether a session is running, mirrored from [sync].
  final ValueNotifier<bool> active = ValueNotifier<bool>(false);

  Timer? _poll;
  Timer? _emergencyTimer;
  String? _helperCache;
  bool _helperResolved = false;
  bool? _autoStartCache;
  DateTime? _autoStartCheckedAt;
  DateTime? _lastLaunch;
  int _seenLines = 0;
  int _emergencyUntil = 0;
  bool _lastEnabled = false;
  bool _disposed = false;
  List<String> _lastExecutables = const <String>[];

  /// Block events, newest last; only `blocked` lines are delivered.
  Stream<WindowsBlockEvent> get events => _events.stream;

  /// Mirrors Focus Mode and the effective exe list to the helper.
  Future<void> sync({
    required bool enabled,
    required List<String> executables,
  }) async {
    if (!isSupported) {
      return;
    }
    _lastEnabled = enabled;
    _lastExecutables = executables;
    if (!enabled) {
      // A finished session starts the next one with a clean slate.
      _emergencyUntil = 0;
      _emergencyTimer?.cancel();
      _emergencyTimer = null;
    }
    active.value = enabled;
    _startPolling();
    await _writeState();
    if (enabled) {
      await _ensureHelper();
    }
  }

  /// Reads the heartbeat, the Run key and the helper location.
  Future<WindowsBlockerStatus> status() async {
    if (!isSupported) {
      return const WindowsBlockerStatus();
    }
    final Map<String, dynamic>? beat = _readJson(_heartbeatFile);
    final bool fresh = _isFresh(beat);
    // Read the two fields out of the heartbeat before building the status: a
    // null-aware index inside a `?:` is ambiguous to the parser.
    final Object? elevated = beat == null ? null : beat['elevated'];
    final Object? seen = beat == null ? null : beat['foreground'];
    return WindowsBlockerStatus(
      helperPath: _helperPath,
      running: fresh,
      elevated: fresh && elevated == true,
      autoStart: await _autoStartInstalled(),
      foreground: fresh && seen is String ? seen : null,
    );
  }

  /// Starts the helper, optionally through a UAC prompt.
  Future<bool> startHelper({bool elevated = false}) async {
    if (!isSupported) {
      return false;
    }
    final String? helper = _helperPath;
    if (helper == null) {
      return false;
    }
    try {
      if (elevated) {
        final String path = helper.replaceAll('"', '');
        final ProcessResult result =
            await Process.run('powershell.exe', <String>[
              '-NoProfile',
              '-NonInteractive',
              '-Command',
              'Start-Process -FilePath "$path" -Verb RunAs',
            ]);
        return result.exitCode == 0;
      }
      await Process.start(
        helper,
        const <String>[],
        mode: ProcessStartMode.detached,
      );
      return true;
    } on ProcessException catch (_) {
      return false;
    }
  }

  /// Adds the helper to the Windows Run key.
  Future<bool> installAutoStart() => _toggleAutoStart('--install-autostart');

  /// Removes the helper from the Windows Run key.
  Future<bool> removeAutoStart() => _toggleAutoStart('--remove-autostart');

  /// Opens the emergency window: the helper stops blocking until it ends.
  Future<void> grantEmergencyUnlock(Duration grace) async {
    if (!isSupported) {
      return;
    }
    _emergencyUntil = DateTime.now().add(grace).millisecondsSinceEpoch;
    _emergencyTimer?.cancel();
    _emergencyTimer = Timer(grace, () {
      _emergencyUntil = 0;
      _writeState();
    });
    await _writeState();
  }

  /// Stops the timers; the stream stays open for a rebuilt shell.
  void dispose() {
    _disposed = true;
    _poll?.cancel();
    _poll = null;
    _emergencyTimer?.cancel();
    _emergencyTimer = null;
  }

  Future<bool> _runHelperFlag(String flag) async {
    if (!isSupported) {
      return false;
    }
    final String? helper = _helperPath;
    if (helper == null) {
      return false;
    }
    try {
      final ProcessResult result = await Process.run(helper, <String>[flag]);
      return result.exitCode == 0;
    } on ProcessException catch (_) {
      return false;
    }
  }

  Future<bool> _toggleAutoStart(String flag) async {
    final bool changed = await _runHelperFlag(flag);
    // The cached answer is stale the moment the key is touched.
    _autoStartCache = null;
    _autoStartCheckedAt = null;
    return changed;
  }

  /// Asks `reg.exe` once every ten seconds: the permission screen polls at
  /// 2 s, and a process spawn per tick would be rude.
  Future<bool> _autoStartInstalled() async {
    final DateTime now = DateTime.now();
    final DateTime? checkedAt = _autoStartCheckedAt;
    final bool? cached = _autoStartCache;
    if (cached != null &&
        checkedAt != null &&
        now.difference(checkedAt) < const Duration(seconds: 10)) {
      return cached;
    }
    final bool installed = await _queryAutoStart();
    _autoStartCache = installed;
    _autoStartCheckedAt = now;
    return installed;
  }

  Future<bool> _queryAutoStart() async {
    try {
      final ProcessResult result = await Process.run('reg', <String>[
        'query',
        _runKey,
        '/v',
        _runValue,
      ]);
      return result.exitCode == 0;
    } on ProcessException catch (_) {
      return false;
    }
  }

  Future<void> _ensureHelper() async {
    final String? helper = _helperPath;
    if (helper == null) {
      return;
    }
    if (_isFresh(_readJson(_heartbeatFile))) {
      return;
    }
    final DateTime now = DateTime.now();
    final DateTime? last = _lastLaunch;
    if (last != null && now.difference(last) < _launchCooldown) {
      return;
    }
    _lastLaunch = now;
    await startHelper();
  }

  Future<void> _writeState() async {
    if (!isSupported) {
      return;
    }
    try {
      final Directory folder = Directory(_folder);
      if (!folder.existsSync()) {
        folder.createSync(recursive: true);
      }
      final File file = File(_stateFile);
      final File temp = File('${file.path}.tmp');
      temp.writeAsStringSync(
        jsonEncode(<String, Object?>{
          'enabled': _lastEnabled,
          'blocked': _lastExecutables,
          'emergencyUnlockUntil': _emergencyUntil,
          'flutterPid': pid,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        }),
        flush: true,
      );
      if (file.existsSync()) {
        file.deleteSync();
      }
      temp.renameSync(file.path);
    } on FileSystemException catch (_) {
      // The helper keeps its previous payload; the next change retries.
    }
  }

  void _startPolling() {
    if (_poll != null || _disposed || !isSupported) {
      return;
    }
    _poll = Timer.periodic(_pollInterval, (Timer _) => _drainEvents());
  }

  void _drainEvents() {
    final List<String> lines;
    try {
      final File file = File(_eventsFile);
      if (!file.existsSync()) {
        return;
      }
      lines = const LineSplitter().convert(file.readAsStringSync());
    } on FileSystemException catch (_) {
      return;
    }
    if (lines.length < _seenLines) {
      // The helper rotated the log; start again from the top.
      _seenLines = 0;
    }
    final DateTime cutoff = DateTime.now().subtract(_eventHorizon);
    for (int index = _seenLines; index < lines.length; index += 1) {
      final WindowsBlockEvent? event = WindowsBlockEvent.tryParse(
        lines[index],
      );
      if (event == null || event.at.isBefore(cutoff)) {
        continue;
      }
      _events.add(event);
    }
    _seenLines = lines.length;
  }

  bool _isFresh(Map<String, dynamic>? beat) {
    if (beat == null) {
      return false;
    }
    final Object? alive = beat['aliveAt'];
    if (alive is! num) {
      return false;
    }
    final DateTime at = DateTime.fromMillisecondsSinceEpoch(alive.toInt());
    return DateTime.now().difference(at) < _freshness;
  }

  Map<String, dynamic>? _readJson(String path) {
    try {
      final File file = File(path);
      if (!file.existsSync()) {
        return null;
      }
      final Object? decoded = jsonDecode(file.readAsStringSync());
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FileSystemException catch (_) {
      return null;
    } on FormatException catch (_) {
      return null;
    }
  }

  String? get _helperPath {
    if (!_helperResolved) {
      _helperCache = _resolveHelper();
      _helperResolved = true;
    }
    return _helperCache;
  }

  String? _resolveHelper() {
    if (!isSupported) {
      return null;
    }
    final String? override = Platform.environment['FOCUSGUARD_BLOCKER'];
    if (override != null && override.isNotEmpty && File(override).existsSync()) {
      return override;
    }
    for (final String candidate in _helperCandidates()) {
      if (File(candidate).existsSync()) {
        return candidate;
      }
    }
    return null;
  }

  Iterable<String> _helperCandidates() sync* {
    final String appFolder = File(Platform.resolvedExecutable).parent.path;
    yield _join(appFolder, _helperName);
    yield _join(_join(appFolder, 'blocker'), _helperName);

    // `flutter run` starts in the project folder, so walk up to find the
    // published helper that `windows/blocker/README.md` explains how to build.
    Directory folder = Directory.current;
    for (int level = 0; level < 6; level += 1) {
      final String blocker = _join(_join(folder.path, 'windows'), 'blocker');
      yield _join(blocker, _helperName);
      yield _join(_join(blocker, 'dist'), _helperName);
      yield _join(_join(blocker, 'publish'), _helperName);
      final Directory parent = folder.parent;
      if (parent.path == folder.path) {
        break;
      }
      folder = parent;
    }
  }

  String get _folder {
    final String? local = Platform.environment['LOCALAPPDATA'];
    final String base = local == null || local.isEmpty
        ? Directory.systemTemp.path
        : local;
    return _join(_join(base, 'FocusGuard'), 'blocker');
  }

  String get _stateFile => _join(_folder, 'state.json');

  String get _eventsFile => _join(_folder, 'events.log');

  String get _heartbeatFile => _join(_folder, 'heartbeat.json');

  static String _join(String folder, String name) {
    if (folder.endsWith('\\') || folder.endsWith('/')) {
      return '$folder$name';
    }
    return '$folder\\$name';
  }
}
