import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/theme.dart';
import '../widgets/page_header.dart';
import '../widgets/section_header.dart';
import 'permissions_screen.dart';

/// Preferences, the uninstall PIN and the destructive reset.
///
/// Every switch writes straight through `AppState` into the Hive settings box,
/// so there is no "apply" step and nothing to lose on a restart.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// Focus halves offered by the Pomodoro card.
  static const List<int> _sessionChoices = <int>[25, 50, 60];

  /// Delays offered by the emergency unlock card.
  static const List<int> _emergencyChoices = <int>[1, 2, 5, 10];

  final TextEditingController _pin = TextEditingController();

  /// One-line result of the last PIN action.
  String? _feedback;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _savePin(AppState state) {
    final String value = _pin.text.trim();
    if (value.length != 4) {
      setState(() => _feedback = 'A PIN needs exactly 4 digits.');
      return;
    }
    state.setPin(value);
    _pin.clear();
    setState(() => _feedback = 'PIN saved. Uninstalling now needs it.');
  }

  void _removePin(AppState state) {
    if (!state.verifyPin(_pin.text.trim())) {
      setState(() => _feedback = 'Enter the current PIN to remove it.');
      return;
    }
    state.setPin(null);
    _pin.clear();
    setState(() => _feedback = 'Uninstall PIN removed.');
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final String? feedback = _feedback;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 172),
        children: <Widget>[
          const PageHeader(
            eyebrow: 'Settings',
            title: 'Tune it',
            subtitle: 'Everything stays on this device, in local Hive boxes.',
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Focus'),
          const SizedBox(height: 10),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Column(
              children: <Widget>[
                _SettingRow(
                  icon: Icons.lock_rounded,
                  title: 'Strict mode',
                  subtitle: 'No snoozing or quitting mid-session',
                  value: state.strictMode,
                  onChanged: state.setStrictMode,
                ),
                const _RowDivider(),
                _SettingRow(
                  icon: Icons.emergency_rounded,
                  title: 'Emergency unlock',
                  subtitle:
                      'Wait ${state.emergencyUnlockMinutes} min in the glass '
                      'wall, then the app opens for 5 minutes',
                  value: state.emergencyUnlock,
                  onChanged: state.setEmergencyUnlock,
                ),
                const _RowDivider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.hourglass_bottom_rounded,
                            size: 18,
                            color: AppColors.accentBright,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Emergency delay',
                              style: AppTypography.body.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${state.emergencyUnlockMinutes} min',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.accentBright,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          for (final int minutes in _emergencyChoices)
                            ...<Widget>[
                              Expanded(
                                child: GlassPill(
                                  selected:
                                      state.emergencyUnlockMinutes == minutes,
                                  onTap: () =>
                                      state.setEmergencyUnlockMinutes(minutes),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 9,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '$minutes min',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (minutes != _emergencyChoices.last)
                                const SizedBox(width: 10),
                            ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'How long the glass wall holds before an emergency '
                        'unlock opens the app. Saved in Hive and pushed to the '
                        'Android overlay and the Windows wall alike.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                const _RowDivider(),
                _SettingRow(
                  icon: Icons.bolt_rounded,
                  title: 'Auto start',
                  subtitle: 'Begin a session when you open a blocked app',
                  value: state.autoStart,
                  onChanged: state.setAutoStart,
                ),
                const _RowDivider(),
                _SettingRow(
                  icon: Icons.notifications_none_rounded,
                  title: 'Notifications',
                  subtitle: 'A nudge when you reach for a blocked app',
                  value: state.notificationsEnabled,
                  onChanged: state.setNotificationsEnabled,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Protection'),
          const SizedBox(height: 10),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Column(
              children: <Widget>[
                _SettingRow(
                  icon: Icons.shield_rounded,
                  title: 'Protection',
                  subtitle: 'Block every enabled app',
                  value: state.protectionEnabled,
                  onChanged: state.setProtectionEnabled,
                ),
                const _RowDivider(),
                _SettingRow(
                  icon: Icons.auto_awesome_rounded,
                  title: 'Weekly digest',
                  subtitle: 'A Sunday summary of your week',
                  value: state.weeklyDigest,
                  onChanged: state.setWeeklyDigest,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Native blocking'),
          const SizedBox(height: 10),
          GlassCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.phone_android_rounded,
                      size: 18,
                      color: AppColors.accentBright,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Enforce the blocklist',
                        style: AppTypography.heading.copyWith(fontSize: 17),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Android needs accessibility, usage access and overlay '
                  'permission; Windows needs the background helper and its '
                  'two switches. Both are covered on one screen.',
                  style: AppTypography.body,
                ),
                const SizedBox(height: 16),
                GlassButton(
                  label: 'Permissions & access',
                  icon: Icons.lock_open_rounded,
                  height: 50,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PermissionsScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Session'),
          const SizedBox(height: 10),
          GlassCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Pomodoro focus', style: AppTypography.heading),
                const SizedBox(height: 6),
                Text(
                  'Home runs a 50 / 10 cycle by default: focus, then a '
                  '10 minute break that switches on its own and pauses '
                  'blocking. Pick a shorter focus half here.',
                  style: AppTypography.body,
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    for (final int minutes in _sessionChoices) ...<Widget>[
                      Expanded(
                        child: GlassPill(
                          selected: state.sessionMinutes == minutes,
                          onTap: () => state.setSessionMinutes(minutes),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 9,
                          ),
                          child: Center(
                            child: Text(
                              '$minutes min',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (minutes != _sessionChoices.last)
                        const SizedBox(width: 10),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Uninstall protection'),
          const SizedBox(height: 10),
          GlassCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      state.hasPin ? Icons.lock_rounded : Icons.lock_open_rounded,
                      size: 18,
                      color: state.hasPin
                          ? AppColors.accentBright
                          : AppColors.textTertiary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Uninstall PIN',
                        style: AppTypography.heading.copyWith(fontSize: 17),
                      ),
                    ),
                    GlassPill(
                      selected: state.hasPin,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text(
                        state.hasPin ? 'Set' : 'Not set',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  state.hasPin
                      ? 'A 4-digit PIN is saved. Removing FocusGuard from this '
                            'device asks for it first.'
                      : 'Add a 4-digit PIN so FocusGuard cannot be uninstalled '
                            'in the middle of a session.',
                  style: AppTypography.body,
                ),
                const SizedBox(height: 16),
                GlassTextField(
                  controller: _pin,
                  hintText: state.hasPin ? 'New 4-digit PIN' : '4-digit PIN',
                  prefixIcon: Icons.password_rounded,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  maxLength: 4,
                  obscureText: true,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  onChanged: (_) {
                    if (_feedback != null) {
                      setState(() => _feedback = null);
                    }
                  },
                  onSubmitted: (_) => _savePin(state),
                ),
                if (feedback != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    feedback,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.accentBright,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: GlassButton(
                        label: state.hasPin ? 'Replace PIN' : 'Save PIN',
                        icon: Icons.check_rounded,
                        height: 50,
                        onPressed: () => _savePin(state),
                      ),
                    ),
                    if (state.hasPin) ...<Widget>[
                      const SizedBox(width: 12),
                      Expanded(
                        child: GlassButton(
                          label: 'Remove',
                          height: 50,
                          fillColor: AppColors.danger.withValues(alpha: 0.22),
                          onPressed: () => _removePin(state),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Data'),
          const SizedBox(height: 10),
          GlassCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Reset everything', style: AppTypography.heading),
                const SizedBox(height: 6),
                Text(
                  'Resetting wipes the blocklist, the profiles, the seven-day '
                  'history, the PIN and every preference.',
                  style: AppTypography.body,
                ),
                const SizedBox(height: 18),
                GlassButton(
                  label: 'Reset everything',
                  icon: Icons.delete_outline,
                  height: 52,
                  fillColor: AppColors.danger.withValues(alpha: 0.22),
                  onPressed: () => _confirmReset(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Column(
              children: const <Widget>[
                _InfoRow(
                  icon: Icons.info_outline_rounded,
                  title: 'Version',
                  value: '1.0.0 (1)',
                ),
                _RowDivider(),
                _InfoRow(
                  icon: Icons.smartphone_rounded,
                  title: 'Storage',
                  value: 'Hive · on device',
                ),
                _RowDivider(),
                _InfoRow(
                  icon: Icons.bolt_rounded,
                  title: 'Built with',
                  value: 'Flutter · Liquid Glass',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _confirmReset(BuildContext context) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x99000000),
    builder: (BuildContext dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: GlassCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Reset everything?',
                style: AppTypography.title.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 8),
              Text(
                'Your blocklist, profiles, history and settings go back to the '
                'defaults. This cannot be undone.',
                style: AppTypography.body,
              ),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: GlassButton(
                      label: 'Cancel',
                      height: 50,
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GlassButton(
                      label: 'Reset',
                      height: 50,
                      fillColor: AppColors.danger.withValues(alpha: 0.24),
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  if (confirmed != true) {
    return;
  }
  if (!context.mounted) {
    return;
  }
  AppScope.read(context)?.resetData();
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: AppColors.accentBright),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTypography.caption),
              ],
            ),
          ),
          GlassToggle(
            value: value,
            onChanged: onChanged,
            semanticLabel: title,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: AppColors.textTertiary),
          const SizedBox(width: 14),
          Expanded(child: Text(title, style: AppTypography.body)),
          Text(
            value,
            style: AppTypography.caption.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            Color(0x00FFFFFF),
            Color(0x26FFFFFF),
            Color(0x00FFFFFF),
          ],
        ),
      ),
    );
  }
}
