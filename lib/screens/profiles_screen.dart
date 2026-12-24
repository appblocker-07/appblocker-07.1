import 'package:flutter/material.dart';

import '../data/blocked_app.dart';
import '../data/profile_config.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/theme.dart';
import '../widgets/page_header.dart';

/// The three focus modes, one glass card each.
///
/// Tapping a card makes it the active profile — the card then lights up with a
/// blue glow border — and "Manage blocklist" opens a glass sheet where every
/// app can be switched in or out of that profile on its own.
class ProfilesScreen extends StatelessWidget {
  const ProfilesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 172),
        children: <Widget>[
          const PageHeader(
            eyebrow: 'Profiles',
            title: 'Three modes',
            subtitle:
                'Every profile keeps its own blocklist. Tap a card to make it '
                'the one Focus runs under.',
          ),
          const SizedBox(height: 24),
          for (final ProfileConfig profile in state.profiles)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _ProfileCard(
                profile: profile,
                apps: state.appsIn(profile),
                selected: profile.id == state.activeProfileId,
                onSelect: () => state.selectProfile(profile.id),
                onManage: () => _showProfileApps(context, profile),
              ),
            ),
          const SizedBox(height: 2),
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.shield_rounded,
                  size: 17,
                  color: AppColors.accentBright,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${state.activeProfile.name} is active. Its '
                    '${state.activeProfile.appCount} apps are muted whenever a '
                    'session is running.',
                    style: AppTypography.caption,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.apps,
    required this.selected,
    required this.onSelect,
    required this.onManage,
  });

  final ProfileConfig profile;
  final List<BlockedApp> apps;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final List<Widget> chips = <Widget>[
      for (final BlockedApp app in apps.take(3))
        GlassPill(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            app.name,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      if (apps.length > 3)
        GlassPill(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            '+${apps.length - 3}',
            style: AppTypography.caption.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ),
    ];

    return GlassCard(
      onTap: onSelect,
      padding: const EdgeInsets.all(18),
      // Selecting is the only "state" a card has: a blue halo and a brighter
      // hairline, both still translucent glass.
      glowColor: selected ? AppColors.accent.withValues(alpha: 0.45) : null,
      strokeColor: selected
          ? AppColors.accentBright.withValues(alpha: 0.9)
          : AppColors.glassStroke,
      strokeWidth: selected ? 1.5 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              _ProfileBadge(profile: profile),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      profile.name,
                      style: AppTypography.title.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 3),
                    Text(profile.tagline, style: AppTypography.caption),
                  ],
                ),
              ),
              if (selected)
                GlassPill(
                  selected: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: AppColors.textPrimary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Active',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: chips),
          const SizedBox(height: 14),
          // Sits inside the card's own tap target, so it needs its own
          // gesture detector to open the sheet instead of selecting.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onManage,
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.tune_rounded,
                  size: 15,
                  color: selected
                      ? AppColors.accentBright
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Manage blocklist · ${apps.length} apps',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The tinted rounded badge that stands in for a profile icon.
class _ProfileBadge extends StatelessWidget {
  const _ProfileBadge({required this.profile});

  final ProfileConfig profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            profile.tint.withValues(alpha: 0.9),
            profile.tint.withValues(alpha: 0.35),
          ],
        ),
        border: Border.all(color: AppColors.glassStroke, width: 1),
      ),
      child: Icon(profile.icon, size: 22, color: AppColors.textPrimary),
    );
  }
}

Future<void> _showProfileApps(BuildContext context, ProfileConfig profile) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    builder: (BuildContext sheetContext) =>
        _ProfileAppsSheet(profileId: profile.id),
  );
}

/// The per-profile blocklist, as a scrollable glass sheet.
class _ProfileAppsSheet extends StatelessWidget {
  const _ProfileAppsSheet({required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final List<ProfileConfig> profiles = state.profiles;
    final int index = profiles.indexWhere(
      (ProfileConfig profile) => profile.id == profileId,
    );
    final ProfileConfig profile = index == -1 ? profiles.first : profiles[index];
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: GlassCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    _ProfileBadge(profile: profile),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${profile.name} blocklist',
                        style: AppTypography.title.copyWith(fontSize: 22),
                      ),
                    ),
                    Text(
                      '${profile.appCount}',
                      style: AppTypography.metric.copyWith(fontSize: 22),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Switch an app ON to hold it back in this profile.',
                  style: AppTypography.caption,
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(bottom: 4),
                    children: <Widget>[
                      for (final BlockedApp app in state.blockedApps)
                        _SheetRow(
                          app: app,
                          blocked: profile.blocks(app.id),
                          onChanged: () =>
                              state.toggleProfileApp(profile.id, app.id),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                GlassButton(
                  label: 'Done',
                  height: 50,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
    required this.app,
    required this.blocked,
    required this.onChanged,
  });

  final BlockedApp app;
  final bool blocked;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  app.name,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  // The blocklist master switch still wins: an app parked
                  // there is paused even when this profile lists it.
                  app.enabled
                      ? app.category.label
                      : '${app.category.label} · paused in blocklist',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          GlassToggle(
            value: blocked,
            onChanged: (_) => onChanged(),
            semanticLabel: '${app.name} in this profile',
          ),
        ],
      ),
    );
  }
}
