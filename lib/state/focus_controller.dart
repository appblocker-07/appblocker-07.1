import 'dart:async';

import 'package:flutter/foundation.dart';

/// Which half of the Pomodoro cycle a session is in.
enum FocusPhase {
  /// The 50 minute stretch the blocklist is enforced in.
  focus,

  /// The 10 minute stretch blocking is paused for.
  breakTime,
}

/// Focus session state, exposed as [ValueNotifier]s so the UI subscribes to
/// exactly what it needs:
///
/// * [active] — whether the timer is running; drives the glass button and the
///   vibrancy of the background blobs,
/// * [elapsed] — accumulated session time, ticked once a second,
/// * [focusElapsed] — only the minutes spent in the focus half, which is what
///   gets written into the weekly history,
/// * [phase] and [phaseElapsed] — the Pomodoro cycle: 50 minutes of focus,
///   then 10 minutes of break, switching on its own.
///
/// The *profile* that a session runs under is not session state: it lives in
/// `AppState` with the rest of the persisted settings. There is no backend
/// here either — a session is transient and owned by the widget that creates
/// the controller.
class FocusController {
  FocusController({
    this.tick = const Duration(seconds: 1),
    this.focusLength = const Duration(minutes: 50),
    this.breakLength = const Duration(minutes: 10),
  });

  /// How often [elapsed] advances while a session is running.
  final Duration tick;

  /// Length of the focus half of the cycle.
  final Duration focusLength;

  /// Length of the break half of the cycle.
  final Duration breakLength;

  /// Whether a session is running.
  final ValueNotifier<bool> active = ValueNotifier<bool>(false);

  /// Accumulated time of the current session, breaks included.
  final ValueNotifier<Duration> elapsed = ValueNotifier<Duration>(
    Duration.zero,
  );

  /// Only the focus half of [elapsed]; this is what the history records.
  final ValueNotifier<Duration> focusElapsed = ValueNotifier<Duration>(
    Duration.zero,
  );

  /// Which half of the cycle is running.
  final ValueNotifier<FocusPhase> phase = ValueNotifier<FocusPhase>(
    FocusPhase.focus,
  );

  /// Time spent in the current phase, reset on every switch.
  final ValueNotifier<Duration> phaseElapsed = ValueNotifier<Duration>(
    Duration.zero,
  );

  Timer? _ticker;

  /// Convenience read of [active].
  bool get isActive => active.value;

  /// Whether the session is on its break, i.e. blocking is paused.
  bool get isBreak => phase.value == FocusPhase.breakTime;

  /// How long the running phase lasts.
  Duration get phaseLength => isBreak ? breakLength : focusLength;

  /// Time left in the running phase.
  Duration get remaining {
    final Duration left = phaseLength - phaseElapsed.value;
    return left.isNegative ? Duration.zero : left;
  }

  /// How far through the running phase, 0 → 1.
  double get phaseProgress {
    final int total = phaseLength.inSeconds;
    if (total <= 0) {
      return 0;
    }
    final double raw = phaseElapsed.value.inSeconds / total;
    if (raw <= 0) {
      return 0;
    }
    return raw >= 1 ? 1 : raw;
  }

  /// Starts a paused session, or pauses a running one.
  void toggle() {
    if (isActive) {
      stop();
    } else {
      start();
    }
  }

  /// Starts ticking. [elapsed] is kept, so a paused session resumes.
  void start() {
    if (isActive) {
      return;
    }
    active.value = true;
    _ticker?.cancel();
    _ticker = Timer.periodic(tick, _onTick);
  }

  /// Stops ticking but keeps [elapsed] on screen.
  void stop() {
    _ticker?.cancel();
    _ticker = null;
    active.value = false;
  }

  /// Stops the session and puts every clock back to zero.
  void reset() {
    stop();
    elapsed.value = Duration.zero;
    focusElapsed.value = Duration.zero;
    phaseElapsed.value = Duration.zero;
    phase.value = FocusPhase.focus;
  }

  /// Moves to the other half of the cycle — either when the phase runs out or
  /// when the user skips it.
  void advancePhase() {
    phaseElapsed.value = Duration.zero;
    phase.value = isBreak ? FocusPhase.focus : FocusPhase.breakTime;
  }

  void _onTick(Timer timer) {
    elapsed.value += tick;
    if (!isBreak) {
      focusElapsed.value += tick;
    }
    phaseElapsed.value += tick;
    if (phaseElapsed.value >= phaseLength) {
      // Auto switch: focus → break → focus, for as long as the session runs.
      advancePhase();
    }
  }

  /// Cancels the ticker and disposes every notifier.
  void dispose() {
    _ticker?.cancel();
    _ticker = null;
    active.dispose();
    elapsed.dispose();
    focusElapsed.dispose();
    phase.dispose();
    phaseElapsed.dispose();
  }
}
