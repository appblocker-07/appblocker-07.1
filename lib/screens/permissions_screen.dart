import 'dart:async';

import 'package:flutter/material.dart';

import '../services/blocking_bridge.dart';
import '../services/blocking_bridge_windows.dart';
import '../theme/theme.dart';
import '../widgets/page_header.dart';

/// Walks the user through the permissions the native blocker needs.
///
/// Android gets four rows (accessibility, usage access, overlay, foreground
/// notifications); Windows gets its own three (admin, background service,
/// auto-start). The two sets never mix: only one platform's rows are built.
/// Every row is a glass card with one glass button, and the screen re-checks
/// the real state when the app resumes (Android) or every two seconds
/// (Windows, because the helper reports through a heartbeat file).
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen>
    with WidgetsBindingObserver {
  BlockingPermissions _permissions = const BlockingPermissions();
  WindowsBlockerStatus _windows = const WindowsBlockerStatus();
  bool _loading = true;
  Timer? _ticker;

  bool get _isAndroid => BlockingBridge.isSupported;

  bool get _isWindows => BlockingBridgeWindows.isSupported;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    if (_isWindows) {
      _ticker = Timer.periodic(
        const Duration(seconds: 2),
        (Timer _) => _refresh(),
      );
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    if (_isWindows) {
      final WindowsBlockerStatus status = await BlockingBridgeWindows
          .instance
          .status();
      if (!mounted) {
        return;
      }
      setState(() {
        _windows = status;
        _loading = false;
      });
      return;
    }
    if (!_isAndroid) {
      if (!mounted) {
        return;
      }
      setState(() => _loading = false);
      return;
    }
    final BlockingPermissions permissions = await BlockingBridge
        .checkPermissions();
    if (!mounted) {
      return;
    }
    setState(() {
      _permissions = permissions;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool android = _isAndroid;
    final bool windows = _isWindows;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: <Widget>[
          const Positioned.fill(child: AnimatedGlassBackground()),
          SafeArea(
            child: Column(
              children: <Widget>[
                _TopBar(onBack: () => Navigator.of(context).maybePop()),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
                    children: <Widget>[
                      PageHeader(
                        eyebrow: windows ? 'Windows blocking' : 'Android blocking',
                        title: 'Access, please',
                        subtitle: windows
                            ? 'Windows needs a helper that runs outside '
                                  'FocusGuard, plus two switches so it comes '
                                  'back on its own.'
                            : 'FocusGuard can only hold an app back if '
                                  'Android lets it watch what comes to the '
                                  'front.',
                      ),
                      const SizedBox(height: 18),
                      if (!android && !windows)
                        const _UnsupportedCard()
                      else ...<Widget>[
                        _StatusRow(
                          granted: windows
                              ? _windows.grantedCount
                              : _permissions.grantedCount,
                          total: windows
                              ? WindowsBlockerStatus.totalCount
                              : BlockingPermissions.totalCount,
                          ready: windows
                              ? _windows.canBlock
                              : _permissions.canBlock,
                          loading: _loading,
                          onRefresh: _refresh,
                        ),
                        const SizedBox(height: 14),
                        if (windows) ..._windowsRows() else ..._androidRows(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The four Android rows, unchanged from the accessibility-service build.
  List<Widget> _androidRows() {
    return <Widget>[
      _PermissionTile(
        icon: Icons.accessibility_new_rounded,
        title: 'Accessibility',
        subtitle:
            'Tells FocusGuard which app just came to the front. '
            'No screen content is read.',
        granted: _permissions.accessibility,
        onEnable: BlockingBridge.openAccessibilitySettings,
      ),
      _PermissionTile(
        icon: Icons.query_stats_rounded,
        title: 'Usage access',
        subtitle:
            'Lets the blocker confirm the foreground app once a '
            'second.',
        granted: _permissions.usageAccess,
        onEnable: BlockingBridge.openUsageAccessSettings,
      ),
      _PermissionTile(
        icon: Icons.layers_rounded,
        title: 'Display over other apps',
        subtitle:
            'Raises the fullscreen glass wall on top of the '
            'blocked app.',
        granted: _permissions.overlay,
        onEnable: BlockingBridge.openOverlaySettings,
      ),
      _PermissionTile(
        icon: Icons.notifications_active_rounded,
        title: 'Notifications',
        subtitle:
            'Keeps the foreground service alive while a '
            'session runs.',
        granted: _permissions.notifications,
        onEnable: BlockingBridge.openNotificationSettings,
      ),
      const _ForegroundServiceNote(),
    ];
  }

  /// The three Windows rows: helper permissions, never mixed with Android's.
  List<Widget> _windowsRows() {
    final BlockingBridgeWindows bridge = BlockingBridgeWindows.instance;
    return <Widget>[
      _PermissionTile(
        icon: Icons.admin_panel_settings_rounded,
        title: 'Admin Permission',
        subtitle:
            'Runs the helper elevated, so it can minimise apps that '
            'were started as administrator too.',
        granted: _windows.elevated,
        onEnable: () => bridge.startHelper(elevated: true),
      ),
      _PermissionTile(
        icon: Icons.dns_rounded,
        title: 'Background Service',
        subtitle:
            'Checks the foreground window once a second and '
            'minimises a blocked app.',
        granted: _windows.running,
        onEnable: () => bridge.startHelper(),
      ),
      _PermissionTile(
        icon: Icons.restart_alt_rounded,
        title: 'Auto-start on Boot',
        subtitle:
            'Adds the helper to the Windows Run key, so it is '
            'running again after a reboot.',
        granted: _windows.autoStart,
        onEnable: bridge.installAutoStart,
      ),
      _WindowsHelperNote(status: _windows),
    ];
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: 'Back',
            child: GestureDetector(
              onTap: onBack,
              child: GlassSurface(
                width: 42,
                height: 42,
                borderRadius: const BorderRadius.all(Radius.circular(21)),
                child: const Center(
                  child: Icon(
                    Icons.arrow_back_rounded,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Permissions',
            style: AppTypography.caption.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// "2 of 4 granted" plus a glass refresh button.
class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.granted,
    required this.total,
    required this.ready,
    required this.loading,
    required this.onRefresh,
  });

  final int granted;
  final int total;
  final bool ready;
  final bool loading;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: GlassPill(
              selected: ready,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    ready
                        ? Icons.check_circle_rounded
                        : Icons.warning_amber_rounded,
                    size: 15,
                    color: ready ? AppColors.success : AppColors.warning,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      loading ? 'Checking…' : '$granted of $total granted',
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        GlassButton(
          label: 'Refresh',
          icon: Icons.refresh_rounded,
          height: 44,
          expand: false,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          onPressed: () => onRefresh(),
        ),
      ],
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onEnable,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final Future<void> Function() onEnable;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      strokeColor: granted
          ? AppColors.success.withValues(alpha: 0.45)
          : AppColors.glassStroke,
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  (granted ? AppColors.success : AppColors.accent).withValues(
                    alpha: 0.85,
                  ),
                  (granted ? AppColors.success : AppColors.accent).withValues(
                    alpha: 0.25,
                  ),
                ],
              ),
              border: Border.all(color: AppColors.glassStroke, width: 1),
            ),
            child: Icon(icon, size: 18, color: AppColors.textPrimary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: AppTypography.heading.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 3),
                Text(subtitle, style: AppTypography.caption),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (granted)
            GlassPill(
              selected: true,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 13,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'On',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            )
          else
            GlassButton(
              label: 'Enable',
              height: 40,
              expand: false,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              onPressed: () => onEnable(),
            ),
        ],
      ),
    );
  }
}

class _ForegroundServiceNote extends StatelessWidget {
  const _ForegroundServiceNote();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.phone_android_rounded,
                size: 17,
                color: AppColors.accentBright,
              ),
              const SizedBox(width: 10),
              Text(
                'Foreground service',
                style: AppTypography.heading.copyWith(fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Declared in the manifest — there is nothing to switch on. It '
            'starts on its own the moment the accessibility service connects, '
            'and it only holds back apps while Focus Mode is ON on Home.',
            style: AppTypography.caption,
          ),
        ],
      ),
    );
  }
}

class _WindowsHelperNote extends StatelessWidget {
  const _WindowsHelperNote({required this.status});

  final WindowsBlockerStatus status;

  @override
  Widget build(BuildContext context) {
    final String? path = status.helperPath;
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.desktop_windows_rounded,
                size: 17,
                color: AppColors.accentBright,
              ),
              const SizedBox(width: 10),
              Text(
                'Background helper',
                style: AppTypography.heading.copyWith(fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            path == null
                ? 'FocusGuardBlocker.exe was not found. Build '
                      'windows/blocker (see its README) and put the exe next '
                      'to focus_guard.exe — the helper is looked for beside '
                      'the app and in windows/blocker/dist.'
                : 'Running from $path. It shares three JSON files with '
                      'FocusGuard in %LOCALAPPDATA%\\FocusGuard\\blocker, so '
                      'there is no port to open and no plugin to install.',
            style: AppTypography.caption,
          ),
          if (status.foreground != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'The helper last saw ${status.foreground} in front.',
              style: AppTypography.caption.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              const Icon(
                Icons.key_rounded,
                size: 14,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Run key: HKCU\\Software\\Microsoft\\Windows\\'
                  'CurrentVersion\\Run → FocusGuardBlocker',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnsupportedCard extends StatelessWidget {
  const _UnsupportedCard();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.tips_and_updates_rounded,
                size: 18,
                color: AppColors.warning,
              ),
              const SizedBox(width: 10),
              Text(
                'Android & Windows only',
                style: AppTypography.heading.copyWith(fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Native blocking — the accessibility service on Android, the '
            'background helper on Windows — only exists on those platforms. '
            'Everything else in FocusGuard keeps working; the blocklist simply '
            'stays a plan instead of a wall.',
            style: AppTypography.body,
          ),
        ],
      ),
    );
  }
}
