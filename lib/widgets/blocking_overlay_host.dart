import 'dart:async';

import 'package:flutter/material.dart';

import '../services/blocking_bridge_windows.dart';
import 'focus_wall.dart';

/// Puts the focus wall above the shell when the Windows helper reports a
/// blocked app.
///
/// Nothing is subscribed off Windows, so on Android the widget is a plain
/// [Stack] that hands its child straight through — the five tabs keep working
/// exactly as they did.
class BlockingOverlayHost extends StatefulWidget {
  const BlockingOverlayHost({
    super.key,
    required this.child,
    required this.onEmergencyUnlock,
    this.allowEmergency = true,
    this.emergencyWait = const Duration(minutes: 2),
  });

  /// The shell: background, the tab stack and the bottom navigation.
  final Widget child;

  /// Grants the emergency window on the native side.
  final VoidCallback onEmergencyUnlock;

  /// Whether the wall offers the emergency button at all.
  final bool allowEmergency;

  /// How long the wall makes the user wait before it unlocks.
  final Duration emergencyWait;

  @override
  State<BlockingOverlayHost> createState() => _BlockingOverlayHostState();
}

class _BlockingOverlayHostState extends State<BlockingOverlayHost> {
  StreamSubscription<WindowsBlockEvent>? _subscription;
  String? _blockedApp;

  @override
  void initState() {
    super.initState();
    if (!BlockingBridgeWindows.isSupported) {
      return;
    }
    _subscription = BlockingBridgeWindows.instance.events.listen(_onBlocked);
    BlockingBridgeWindows.instance.active.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    BlockingBridgeWindows.instance.active.removeListener(_onSessionChanged);
    super.dispose();
  }

  /// A finished session tears the wall down with it.
  void _onSessionChanged() {
    final bool active = BlockingBridgeWindows.instance.active.value;
    if (!active && _blockedApp != null && mounted) {
      setState(() => _blockedApp = null);
    }
  }

  void _onBlocked(WindowsBlockEvent event) {
    if (!mounted) {
      return;
    }
    setState(() => _blockedApp = event.displayName);
  }

  void _unlock() {
    widget.onEmergencyUnlock();
    if (!mounted) {
      return;
    }
    setState(() => _blockedApp = null);
  }

  @override
  Widget build(BuildContext context) {
    final String? blocked = _blockedApp;
    return Stack(
      children: <Widget>[
        widget.child,
        if (blocked != null)
          Positioned.fill(
            child: FocusWall(
              appName: blocked,
              allowEmergency: widget.allowEmergency,
              wait: widget.emergencyWait,
              onBack: () => setState(() => _blockedApp = null),
              onUnlock: _unlock,
            ),
          ),
      ],
    );
  }
}
