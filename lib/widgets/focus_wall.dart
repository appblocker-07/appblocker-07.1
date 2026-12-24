import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme.dart';

/// The fullscreen glass wall, drawn in Flutter.
///
/// This is the Windows twin of `FocusOverlayActivity` on Android: the backdrop
/// is blurred with a [BackdropFilter], a dark scrim and an accent glow sit on
/// top of it, and the message lives in the same [GlassCard] the rest of the app
/// uses — *"Focus Mode ON Hai"*, one glass **Wapas Jao** button and the
/// emergency unlock that makes the user wait two minutes.
class FocusWall extends StatefulWidget {
  const FocusWall({
    super.key,
    required this.appName,
    required this.onBack,
    required this.onUnlock,
    this.allowEmergency = true,
    this.wait = const Duration(minutes: 2),
    this.grace = const Duration(minutes: 5),
  });

  /// The app the helper just minimised, already prettified.
  final String appName;

  /// Dismisses the wall (the helper has already sent the app home).
  final VoidCallback onBack;

  /// Called when the two minute wait has finished.
  final VoidCallback onUnlock;

  /// Whether the emergency button is offered at all.
  final bool allowEmergency;

  /// How long the emergency unlock makes the user wait.
  final Duration wait;

  /// How long the unlock then lasts.
  final Duration grace;

  @override
  State<FocusWall> createState() => _FocusWallState();
}

class _FocusWallState extends State<FocusWall> {
  Timer? _ticker;
  Duration? _remaining;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// `1:42` — the same mm:ss the Android countdown uses.
  String get _clock {
    final Duration left = _remaining ?? Duration.zero;
    final String seconds = (left.inSeconds % 60).toString().padLeft(2, '0');
    return '${left.inMinutes}:$seconds';
  }

  String get _emergencyLabel => _remaining == null
      ? 'Emergency Unlock (${widget.wait.inMinutes} min wait)'
      : 'Unlocking in $_clock';

  void _startEmergency() {
    if (_remaining != null) {
      return;
    }
    setState(() => _remaining = widget.wait);
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final Duration next =
          (_remaining ?? Duration.zero) - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        timer.cancel();
        _ticker = null;
        setState(() => _remaining = Duration.zero);
        widget.onUnlock();
        return;
      }
      setState(() => _remaining = next);
    });
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): widget.onBack,
      },
      child: Focus(
        autofocus: true,
        child: Stack(
          children: <Widget>[
            // The shell behind the wall, blurred and dimmed.
            Positioned.fill(
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: AppColors.glassBlurSigma,
                    sigmaY: AppColors.glassBlurSigma,
                  ),
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.66),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.8, -0.9),
                      radius: 1.4,
                      colors: <Color>[
                        AppColors.accent.withValues(alpha: 0.26),
                        AppColors.accent.withValues(alpha: 0.04),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: _WallCard(
                        appName: widget.appName,
                        emergencyLabel: _emergencyLabel,
                        waiting: _remaining != null,
                        allowEmergency: widget.allowEmergency,
                        graceMinutes: widget.grace.inMinutes,
                        onBack: widget.onBack,
                        onEmergency: _startEmergency,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WallCard extends StatelessWidget {
  const _WallCard({
    required this.appName,
    required this.emergencyLabel,
    required this.waiting,
    required this.allowEmergency,
    required this.graceMinutes,
    required this.onBack,
    required this.onEmergency,
  });

  final String appName;
  final String emergencyLabel;
  final bool waiting;
  final bool allowEmergency;
  final int graceMinutes;
  final VoidCallback onBack;
  final VoidCallback onEmergency;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(26, 26, 26, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    AppColors.accent.withValues(alpha: 0.9),
                    AppColors.accent.withValues(alpha: 0.25),
                  ],
                ),
                border: Border.all(color: AppColors.glassStroke, width: 1),
              ),
              child: const Icon(
                Icons.shield_rounded,
                size: 28,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: GlassPill(
              selected: true,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Text(
                'Session running'.toUpperCase(),
                style: AppTypography.caption.copyWith(
                  color: AppColors.textTertiary,
                  fontSize: 10,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Focus Mode ON Hai',
            textAlign: TextAlign.center,
            style: AppTypography.display.copyWith(fontSize: 30),
          ),
          const SizedBox(height: 10),
          Text(
            '$appName is held back while your session runs. '
            'The glass is the only thing you need right now.',
            textAlign: TextAlign.center,
            style: AppTypography.body,
          ),
          const SizedBox(height: 26),
          GlassButton(
            label: 'Wapas Jao',
            icon: Icons.arrow_back_rounded,
            height: 54,
            onPressed: onBack,
          ),
          if (allowEmergency) ...<Widget>[
            const SizedBox(height: 12),
            GlassButton(
              label: emergencyLabel,
              icon: waiting ? Icons.timer_rounded : Icons.lock_open_rounded,
              height: 50,
              fillColor: waiting
                  ? AppColors.warning.withValues(alpha: 0.16)
                  : AppColors.glassFill.withValues(alpha: 0.10),
              onPressed: onEmergency,
            ),
          ],
          const SizedBox(height: 14),
          Text(
            'Emergency unlock opens $appName for $graceMinutes minutes, '
            'once per session.',
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
