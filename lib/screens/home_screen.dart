import 'package:flutter/material.dart';

import '../data/profile_config.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../state/focus_controller.dart';
import '../theme/theme.dart';
import '../utils/formatters.dart';
import '../utils/haptics.dart';

/// Home: the greeting, the big circular Liquid Glass focus button, the session
/// clock, the profile pills and today's two headline numbers.
///
/// All session state lives in [FocusController]'s [ValueNotifier]s, so nothing
/// here needs a backend or a state-management package.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.focus});

  /// Session controller owned by the app shell.
  final FocusController focus;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Minutes of the current session already written to [AppState], so stopping
  /// and restarting never double counts. Only focus-half minutes count, so a
  /// 50/10 cycle never credits break time as focus.
  int _recordedMinutes = 0;

  /// Minutes accrued in this session that are not part of today's total yet.
  int get _pendingMinutes {
    final int minutes =
        widget.focus.focusElapsed.value.inMinutes - _recordedMinutes;
    return minutes < 0 ? 0 : minutes;
  }

  @override
  void initState() {
    super.initState();
    // Every automatic focus → break → focus switch gets a thud on Android.
    widget.focus.phase.addListener(_onPhaseChanged);
  }

  @override
  void dispose() {
    widget.focus.phase.removeListener(_onPhaseChanged);
    super.dispose();
  }

  void _onPhaseChanged() {
    Haptics.impact();
  }

  void _toggle() {
    final FocusController focus = widget.focus;
    Haptics.impact();

    if (focus.isActive) {
      final int minutes = focus.focusElapsed.value.inMinutes;
      final int pending = minutes - _recordedMinutes;
      focus.stop();
      if (pending > 0) {
        _recordedMinutes = minutes;
        AppScope.read(context)?.recordFocusSession(pending);
      }
      return;
    }

    if (focus.focusElapsed.value == Duration.zero) {
      _recordedMinutes = 0;
    }
    focus.start();
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final FocusController focus = widget.focus;
    final DateTime now = DateTime.now();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 172),
        children: <Widget>[
          _GreetingHeader(
            greeting: _greeting(now.hour),
            date: shortDate(now),
          ),
          const SizedBox(height: 30),
          Center(
            child: ValueListenableBuilder<bool>(
              valueListenable: focus.active,
              builder: (BuildContext context, bool active, Widget? child) {
                return _FocusButton(active: active, onTap: _toggle);
              },
            ),
          ),
          const SizedBox(height: 30),
          ValueListenableBuilder<bool>(
            valueListenable: focus.active,
            builder: (BuildContext context, bool active, Widget? child) {
              return ValueListenableBuilder<Duration>(
                valueListenable: focus.elapsed,
                builder: (BuildContext context, Duration elapsed, Widget? child) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _TimerCard(
                        elapsed: elapsed,
                        active: active,
                        profileName: state.activeProfile.name,
                        blockedCount: state.activeProfileApps.length,
                        phase: focus.phase.value,
                        remaining: focus.remaining,
                        progress: focus.phaseProgress,
                        focusMinutes: focus.focusLength.inMinutes,
                        breakMinutes: focus.breakLength.inMinutes,
                        onSkipPhase: focus.advancePhase,
                      ),
                      const SizedBox(height: 16),
                      _ProfileSelector(
                        profiles: state.profiles,
                        selectedId: state.activeProfileId,
                        onSelected: state.selectProfile,
                      ),
                      const SizedBox(height: 16),
                      // Intrinsic height keeps the two cards the same
                      // size even when one label wraps.
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Expanded(
                              child: _StatCard(
                                icon: Icons.timer_outlined,
                                tint: AppColors.accentBright,
                                value: formatMinutes(
                                  state.focusMinutesToday + _pendingMinutes,
                                ),
                                label: 'Focus today',
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _StatCard(
                                icon: Icons.block_rounded,
                                tint: AppColors.blobPink,
                                value: '${state.blockedToday}',
                                label: 'Blocked attempts',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

/// "Good Afternoon" plus the date in a small glass pill.
class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({required this.greeting, required this.date});

  final String greeting;
  final String date;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(greeting, style: AppTypography.display.copyWith(fontSize: 36)),
        const SizedBox(height: 14),
        GlassPill(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.calendar_today_rounded,
                size: 13,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                date,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The big circular Liquid Glass button.
///
/// Off: plain translucent white glass. On: the same glass filled with a
/// translucent blue → purple gradient, a breathing glow and an expanding ring,
/// with the label switching to "Tap to Stop".
class _FocusButton extends StatefulWidget {
  const _FocusButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  State<_FocusButton> createState() => _FocusButtonState();
}

class _FocusButtonState extends State<_FocusButton>
    with SingleTickerProviderStateMixin {
  static const double _diameter = 226;
  static const BorderRadius _circle = BorderRadius.all(
    Radius.circular(_diameter / 2),
  );

  static const List<BoxShadow> _restingShadows = <BoxShadow>[
    BoxShadow(
      color: Color(0x40000000),
      blurRadius: 34,
      spreadRadius: -10,
      offset: Offset(0, 18),
    ),
    BoxShadow(
      color: Color(0x1AFFFFFF),
      blurRadius: 1,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> _activeShadows = <BoxShadow>[
    BoxShadow(
      color: Color(0x591E1B4B),
      blurRadius: 40,
      spreadRadius: -12,
      offset: Offset(0, 20),
    ),
    BoxShadow(
      color: Color(0x1AFFFFFF),
      blurRadius: 1,
      offset: Offset(0, 1),
    ),
  ];

  /// Drives the breathing glow and the expanding ring while a session runs.
  late final AnimationController _pulse;

  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (widget.active) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _FocusButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active == oldWidget.active) {
      return;
    }
    if (widget.active) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _diameter + 64,
      height: _diameter + 64,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (BuildContext context, Widget? child) {
          final bool active = widget.active;
          final double breath = Curves.easeInOut.transform(_pulse.value);

          return Stack(
            alignment: Alignment.center,
            children: <Widget>[
              if (active)
                Container(
                  width: _diameter + 34,
                  height: _diameter + 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.accent.withValues(
                          alpha: 0.16 + 0.24 * breath,
                        ),
                        blurRadius: 42 + 30 * breath,
                        spreadRadius: 2 + 8 * breath,
                      ),
                      BoxShadow(
                        color: AppColors.blobPurple.withValues(
                          alpha: 0.14 + 0.2 * breath,
                        ),
                        blurRadius: 60 + 34 * breath,
                        spreadRadius: -10,
                      ),
                    ],
                  ),
                ),
              if (active)
                Container(
                  width: _diameter + 8 + 20 * breath,
                  height: _diameter + 8 + 20 * breath,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.accentBright.withValues(
                        alpha: 0.34 * (1 - breath),
                      ),
                      width: 1.4,
                    ),
                  ),
                ),
              child!,
            ],
          );
        },
        // Built once per state change, not once per pulse frame, so the
        // backdrop blur behind the glass is the only thing repainting.
        child: Semantics(
          button: true,
          toggled: widget.active,
          label: widget.active ? 'Stop focus session' : 'Start focus session',
          child: AnimatedScale(
            scale: _pressed ? 0.95 : 1,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              onTap: widget.onTap,
              child: _buildGlass(active: widget.active),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlass({required bool active}) {
    return GlassSurface(
      width: _diameter,
      height: _diameter,
      borderRadius: _circle,
      fillColor: active
          ? AppColors.glassHighlight.withValues(alpha: 0.18)
          : AppColors.glassFill,
      shadows: active ? _activeShadows : _restingShadows,
      child: SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: active
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      AppColors.blobBlue.withValues(alpha: 0.6),
                      AppColors.accent.withValues(alpha: 0.5),
                      AppColors.blobPurple.withValues(alpha: 0.56),
                    ],
                    stops: const <double>[0.0, 0.5, 1.0],
                  )
                : null,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  active
                      ? Icons.pause_rounded
                      : Icons.center_focus_strong_rounded,
                  size: 34,
                  color: AppColors.textPrimary,
                ),
                const SizedBox(height: 12),
                Text(
                  active ? 'Tap to Stop' : 'Tap to Focus',
                  style: AppTypography.button.copyWith(
                    fontSize: 18,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  active ? 'In focus' : 'Start a session',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The session clock, big and bold, inside a glass card — plus the Pomodoro
/// strip that runs the 50 / 10 cycle underneath it.
class _TimerCard extends StatelessWidget {
  const _TimerCard({
    required this.elapsed,
    required this.active,
    required this.profileName,
    required this.blockedCount,
    required this.phase,
    required this.remaining,
    required this.progress,
    required this.focusMinutes,
    required this.breakMinutes,
    required this.onSkipPhase,
  });

  final Duration elapsed;
  final bool active;

  /// Name of the selected profile, shown under the clock.
  final String profileName;

  /// How many apps that profile holds back.
  final int blockedCount;

  /// Which half of the Pomodoro cycle is running.
  final FocusPhase phase;

  /// Time left in that half.
  final Duration remaining;

  /// How far through that half, 0 → 1.
  final double progress;

  /// Length of the focus half, in minutes.
  final int focusMinutes;

  /// Length of the break half, in minutes.
  final int breakMinutes;

  /// Switches to the other half without waiting for the clock.
  final VoidCallback onSkipPhase;

  @override
  Widget build(BuildContext context) {
    final bool resting = phase == FocusPhase.breakTime;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: Column(
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              _StatusDot(active: active, resting: resting),
              const SizedBox(width: 8),
              Text(
                active
                    ? (resting ? 'ON BREAK' : 'SESSION RUNNING')
                    : 'SESSION PAUSED',
                style: AppTypography.eyebrow,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            formatHms(elapsed),
            textAlign: TextAlign.center,
            style: AppTypography.display.copyWith(
              fontSize: 46,
              letterSpacing: -1.4,
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$profileName profile · $blockedCount apps held back',
            textAlign: TextAlign.center,
            style: AppTypography.caption,
          ),
          const SizedBox(height: 18),
          _PomodoroStrip(
            resting: resting,
            active: active,
            remaining: remaining,
            progress: progress,
            focusMinutes: focusMinutes,
            breakMinutes: breakMinutes,
            onSkip: onSkipPhase,
          ),
        ],
      ),
    );
  }
}

/// Focus 50 · Break 10, the countdown for the running half, and a glass track
/// that fills as the half runs out. On a break the strip turns amber and says
/// that blocking is paused.
class _PomodoroStrip extends StatelessWidget {
  const _PomodoroStrip({
    required this.resting,
    required this.active,
    required this.remaining,
    required this.progress,
    required this.focusMinutes,
    required this.breakMinutes,
    required this.onSkip,
  });

  final bool resting;
  final bool active;
  final Duration remaining;
  final double progress;
  final int focusMinutes;
  final int breakMinutes;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final Color tint = resting ? AppColors.warning : AppColors.accentBright;
    final LinearGradient gradient = resting
        ? LinearGradient(
            colors: <Color>[
              AppColors.warning.withValues(alpha: 0.95),
              AppColors.warning.withValues(alpha: 0.4),
            ],
          )
        : AppColors.barGradient;

    // Both pills are flexible: on a narrow phone the labels ellipsise
    // instead of striping the card with an overflow warning.
    return Column(
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(
              child: GlassPill(
                selected: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      resting
                          ? Icons.local_cafe_rounded
                          : Icons.center_focus_strong_rounded,
                      size: 13,
                      color: tint,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        resting
                            ? 'BREAK $breakMinutes'
                            : 'FOCUS $focusMinutes',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 10,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatClock(remaining.inSeconds),
              style: AppTypography.heading.copyWith(
                fontSize: 16,
                letterSpacing: 0.2,
                color: active ? AppColors.textPrimary : AppColors.textTertiary,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: GlassPill(
                onTap: onSkip,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                child: Text(
                  resting ? 'Skip break' : 'Skip',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 6,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Color(0x1FFFFFFF),
                    borderRadius: BorderRadius.all(Radius.circular(100)),
                  ),
                ),
              ),
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: const BorderRadius.all(
                      Radius.circular(100),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          resting
              ? 'Break time — blocking is paused until the cycle switches back.'
              : 'Focus time — a break starts on its own at $focusMinutes min.',
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(
            color: AppColors.textTertiary,
          ),
        ),
      ],
    );
  }
}

/// Study / Work / Sleep, as three glass pills.
///
/// The selection lives in [AppState] (and in Hive), so it survives a restart
/// and stays in step with the Profiles screen.
class _ProfileSelector extends StatelessWidget {
  const _ProfileSelector({
    required this.profiles,
    required this.selectedId,
    required this.onSelected,
  });

  final List<ProfileConfig> profiles;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (int index = 0; index < profiles.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(width: 10),
          Expanded(
            child: _ProfilePill(
              profile: profiles[index],
              selected: profiles[index].id == selectedId,
              onTap: () => onSelected(profiles[index].id),
            ),
          ),
        ],
      ],
    );
  }
}

class _ProfilePill extends StatelessWidget {
  const _ProfilePill({
    required this.profile,
    required this.selected,
    required this.onTap,
  });

  final ProfileConfig profile;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassPill(
      selected: selected,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            profile.icon,
            size: 15,
            color: selected ? AppColors.textPrimary : AppColors.textTertiary,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              profile.name,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One of the two small headline cards at the bottom of the screen.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.tint,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color tint;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  tint.withValues(alpha: 0.85),
                  tint.withValues(alpha: 0.25),
                ],
              ),
              border: Border.all(color: AppColors.glassStroke, width: 1),
            ),
            child: Icon(icon, size: 17, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 14),
          Text(value, style: AppTypography.metric),
          const SizedBox(height: 4),
          Text(label, style: AppTypography.caption),
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.active, this.resting = false});

  final bool active;

  /// Whether the session is on its Pomodoro break.
  final bool resting;

  @override
  Widget build(BuildContext context) {
    final Color dot = !active
        ? AppColors.textQuaternary
        : (resting ? AppColors.warning : AppColors.accentBright);
    final Color glow = resting ? AppColors.warning : AppColors.accent;

    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: dot,
        boxShadow: active
            ? <BoxShadow>[
                BoxShadow(
                  color: glow.withValues(alpha: 0.75),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );
  }
}

String _greeting(int hour) {
  if (hour < 12) {
    return 'Good Morning';
  }
  if (hour < 18) {
    return 'Good Afternoon';
  }
  return 'Good Evening';
}
