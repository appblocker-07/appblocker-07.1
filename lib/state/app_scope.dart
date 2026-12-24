import 'package:flutter/widgets.dart';

import 'app_state.dart';

/// Hands [AppState] to the widget tree and rebuilds dependents whenever it
/// notifies.
///
/// `AppScope.of(context)` subscribes the calling widget; `AppScope.read(context)`
/// reads the state once from a callback without subscribing.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final AppState? state = maybeOf(context);
    assert(state != null, 'AppScope.of() called without an AppScope above.');
    return state!;
  }

  static AppState? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier;
  }

  /// Reads the state from callbacks without subscribing to it.
  static AppState? read(BuildContext context) {
    return context.getInheritedWidgetOfExactType<AppScope>()?.notifier;
  }
}
