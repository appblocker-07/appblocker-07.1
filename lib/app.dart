import 'package:flutter/material.dart';

import 'screens/blocklist_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profiles_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stats_screen.dart';
import 'services/blocking_sync.dart';
import 'state/app_scope.dart';
import 'state/app_state.dart';
import 'state/focus_controller.dart';
import 'theme/theme.dart';
import 'utils/haptics.dart';
import 'widgets/blocking_overlay_host.dart';

/// FocusGuard: five tabs of liquid glass floating over an animated blob
/// canvas.
class FocusGuardApp extends StatelessWidget {
  const FocusGuardApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'FocusGuard',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: RootShell(state: state),
      ),
    );
  }
}

/// Owns the selected tab, paints the shared background behind every screen,
/// keeps the native blockers in step with Focus Mode and raises the Windows
/// focus wall above everything when the helper reports a blocked app.
class RootShell extends StatefulWidget {
  const RootShell({super.key, required this.state});

  /// The app state the blocking bridge reads from.
  final AppState state;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell>
    with SingleTickerProviderStateMixin {
  static const List<GlassNavDestination> _destinations = <GlassNavDestination>[
    GlassNavDestination(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    GlassNavDestination(
      icon: Icons.grid_view_outlined,
      activeIcon: Icons.grid_view_rounded,
      label: 'Blocklist',
    ),
    GlassNavDestination(
      icon: Icons.groups_outlined,
      activeIcon: Icons.groups_rounded,
      label: 'Profiles',
    ),
    GlassNavDestination(
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart_rounded,
      label: 'Stats',
    ),
    GlassNavDestination(
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
      label: 'Settings',
    ),
  ];

  /// Owns the focus session for the whole shell, so switching tabs (or the
  /// background vibe) never interrupts a running session. The focus half of
  /// the Pomodoro cycle follows Settings; the break half is always 10 minutes.
  late final FocusController _focus = FocusController(
    focusLength: Duration(minutes: widget.state.sessionMinutes),
  );

  /// Pushes Focus Mode and the effective blocklist to the native side.
  late final BlockingSync _blocking;

  /// How long a Windows emergency unlock lasts, matching the native wall.
  static const Duration _emergencyGrace = Duration(minutes: 5);

  /// Fades and lifts the incoming tab in. The stack itself is untouched, so
  /// every screen keeps its scroll position across a switch.
  late final AnimationController _tabFade;
  late final CurvedAnimation _tabCurve;
  late final Animation<Offset> _tabOffset;

  int _index = 0;

  @override
  void initState() {
    super.initState();
    _blocking = BlockingSync(state: widget.state, focus: _focus);
    _tabFade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: 1,
    );
    _tabCurve = CurvedAnimation(parent: _tabFade, curve: Curves.easeOutCubic);
    _tabOffset = Tween<Offset>(
      begin: const Offset(0, 0.02),
      end: Offset.zero,
    ).animate(_tabCurve);
  }

  @override
  void dispose() {
    _tabCurve.dispose();
    _tabFade.dispose();
    _blocking.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _index) {
      return;
    }
    Haptics.select();
    setState(() => _index = index);
    _tabFade.forward(from: 0);
  }

  /// Lets a blocked Windows app through for five minutes.
  void _grantEmergencyUnlock() {
    _blocking.grantEmergencyUnlock(_emergencyGrace);
  }

  @override
  Widget build(BuildContext context) {
    // Reading the state here keeps the wall's countdown in step with the
    // delay chosen in Settings, without the host having to hold a listener.
    final AppState state = AppScope.of(context);

    // The host wraps the whole Scaffold, navigation pill included, so the wall
    // is genuinely fullscreen. Off Windows it is a transparent pass-through.
    return BlockingOverlayHost(
      onEmergencyUnlock: _grantEmergencyUnlock,
      emergencyWait: Duration(minutes: state.emergencyUnlockMinutes),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: Stack(
          children: <Widget>[
            Positioned.fill(
              child: ValueListenableBuilder<bool>(
                valueListenable: _focus.active,
                builder: (BuildContext context, bool active, Widget? child) {
                  // The blobs swell and brighten while a session is running.
                  return AnimatedGlassBackground(vibrancy: active ? 1 : 0);
                },
              ),
            ),
            Positioned.fill(
              child: FadeTransition(
                opacity: _tabCurve,
                child: SlideTransition(
                  position: _tabOffset,
                  child: IndexedStack(
                    index: _index,
                    children: <Widget>[
                      HomeScreen(focus: _focus),
                      const BlocklistScreen(),
                      const ProfilesScreen(),
                      const StatsScreen(),
                      const SettingsScreen(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: GlassBottomNav(
          destinations: _destinations,
          currentIndex: _index,
          onSelected: _selectTab,
        ),
      ),
    );
  }
}
