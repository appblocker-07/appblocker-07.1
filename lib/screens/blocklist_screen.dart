import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/blocked_app.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/theme.dart';
import '../widgets/app_glyph.dart';
import '../widgets/page_header.dart';
import '../widgets/section_header.dart';

/// The blocklist: a glass search field, one glass card per app with its own
/// glass switch, and an inline glass form for adding a custom app.
///
/// A switch that is ON means "blocked whenever Focus is running"; the apps a
/// profile actually applies are decided on the Profiles screen.
class BlocklistScreen extends StatefulWidget {
  const BlocklistScreen({super.key});

  @override
  State<BlocklistScreen> createState() => _BlocklistScreenState();
}

class _BlocklistScreenState extends State<BlocklistScreen> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _draft = TextEditingController();
  final TextEditingController _packageDraft = TextEditingController();
  final TextEditingController _exeDraft = TextEditingController();

  String _query = '';
  String _newName = '';
  String _newPackage = '';
  String _newExe = '';
  bool _adding = false;
  AppCategory _category = AppCategory.social;

  @override
  void dispose() {
    _search.dispose();
    _draft.dispose();
    _packageDraft.dispose();
    _exeDraft.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  void _addCustomApp(AppState state) {
    final String name = _newName.trim();
    if (name.isEmpty) {
      return;
    }
    state.addBlockedApp(
      BlockedApp(
        id: _slugFor(name),
        name: name,
        category: _category,
        packageName: _newPackage.trim(),
        windowsExecutable: _newExe.trim(),
      ),
    );
    HapticFeedback.lightImpact();
    _draft.clear();
    _packageDraft.clear();
    _exeDraft.clear();
    setState(() {
      _newName = '';
      _newPackage = '';
      _newExe = '';
      _adding = false;
    });
  }

  List<BlockedApp> _visible(List<BlockedApp> apps) {
    final String query = _query.trim().toLowerCase();
    if (query.isEmpty) {
      return apps;
    }
    return apps
        .where(
          (BlockedApp app) =>
              app.name.toLowerCase().contains(query) ||
              app.category.label.toLowerCase().contains(query),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final List<BlockedApp> apps = state.blockedApps;
    final List<BlockedApp> visible = _visible(apps);
    final int blocking = state.activeAppCount;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 172),
        children: <Widget>[
          const PageHeader(
            eyebrow: 'Blocklist',
            title: 'What stays out',
            subtitle:
                'Switch an app ON and it is blocked every time Focus is '
                'running. Long-press a card to remove it.',
          ),
          const SizedBox(height: 22),
          GlassTextField(
            controller: _search,
            hintText: 'Search apps or categories',
            prefixIcon: Icons.search_rounded,
            textInputAction: TextInputAction.search,
            onChanged: (String value) => setState(() => _query = value),
            trailing: _query.isEmpty
                ? null
                : Semantics(
                    button: true,
                    label: 'Clear search',
                    child: GestureDetector(
                      onTap: _clearSearch,
                      child: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: GlassPill(
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.shield_rounded,
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$blocking blocking',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassPill(
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.do_not_disturb_on_rounded,
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${apps.length - blocking} paused',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Blocked while the ${state.activeProfile.name} profile runs · '
            '${state.activeProfileApps.length} apps',
            style: AppTypography.caption,
          ),
          const SizedBox(height: 18),
          GlassButton(
            label: _adding ? 'Close the form' : 'Add a custom app',
            icon: _adding ? Icons.close_rounded : Icons.add_rounded,
            onPressed: () => setState(() => _adding = !_adding),
          ),
          if (_adding) ...<Widget>[
            const SizedBox(height: 14),
            GlassCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('New app', style: AppTypography.heading),
                  const SizedBox(height: 6),
                  Text(
                    'It joins the blocklist and the '
                    '${state.activeProfile.name} profile straight away.',
                    style: AppTypography.body,
                  ),
                  const SizedBox(height: 16),
                  GlassTextField(
                    controller: _draft,
                    hintText: 'App name',
                    prefixIcon: Icons.apps_rounded,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    onChanged: (String value) =>
                        setState(() => _newName = value),
                    onSubmitted: (_) => _addCustomApp(state),
                  ),
                  const SizedBox(height: 12),
                  GlassTextField(
                    controller: _packageDraft,
                    hintText: 'Android package (optional)',
                    prefixIcon: Icons.android_rounded,
                    textInputAction: TextInputAction.next,
                    onChanged: (String value) =>
                        setState(() => _newPackage = value),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'A package lets Android actually block it — for example '
                    'com.instagram.android.',
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: 12),
                  GlassTextField(
                    controller: _exeDraft,
                    hintText: 'Windows executable (optional)',
                    prefixIcon: Icons.desktop_windows_rounded,
                    textInputAction: TextInputAction.next,
                    onChanged: (String value) =>
                        setState(() => _newExe = value),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'The .exe the Windows helper minimises, for example '
                    'chrome.exe.',
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: 16),
                  Text('Category', style: AppTypography.caption),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final AppCategory category in AppCategory.values)
                        GlassPill(
                          selected: _category == category,
                          onTap: () => setState(() => _category = category),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                category.icon,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                category.label,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  GlassButton(
                    label: 'Add to blocklist',
                    icon: Icons.playlist_add_rounded,
                    height: 52,
                    onPressed: _newName.trim().isEmpty
                        ? null
                        : () => _addCustomApp(state),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          SectionHeader(
            title: _query.isEmpty ? 'Apps' : 'Results',
            action: Text(
              '${visible.length} of ${apps.length}',
              style: AppTypography.caption,
            ),
          ),
          const SizedBox(height: 12),
          if (apps.isEmpty)
            GlassCard(
              child: Text(
                'The blocklist is empty. Add the first app you want out of '
                'your day.',
                style: AppTypography.body,
              ),
            )
          else if (visible.isEmpty)
            GlassCard(
              child: Text(
                'Nothing matches “${_query.trim()}”. Try another name or '
                'category.',
                style: AppTypography.body,
              ),
            )
          else
            for (final BlockedApp app in visible)
              _AppTile(
                app: app,
                blockedInProfile: state.activeProfile.blocks(app.id),
                onToggle: () => state.toggleApp(app.id),
                onRemove: () {
                  HapticFeedback.mediumImpact();
                  state.removeBlockedApp(app.id);
                },
              ),
        ],
      ),
    );
  }
}

/// One app row: glass card, tinted glyph, name, meta line and a glass switch.
class _AppTile extends StatelessWidget {
  const _AppTile({
    required this.app,
    required this.blockedInProfile,
    required this.onToggle,
    required this.onRemove,
  });

  final BlockedApp app;
  final bool blockedInProfile;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onRemove,
      child: GlassCard(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        strokeColor: app.enabled
            ? AppColors.glassStroke
            : AppColors.glassStroke.withValues(alpha: 0.18),
        child: Row(
          children: <Widget>[
            AppGlyph(category: app.category, size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    app.name,
                    style: AppTypography.heading.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${app.category.label} · ${app.blockedCount} blocks',
                    style: AppTypography.caption,
                  ),
                  if (app.isEnforceable || app.isEnforceableOnWindows)
                    ...<Widget>[
                      const SizedBox(height: 3),
                      Text(
                        <String>[
                          if (app.isEnforceable) app.packageName,
                          if (app.isEnforceableOnWindows)
                            app.windowsExecutable,
                        ].join('  ·  '),
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textQuaternary,
                        ),
                      ),
                    ],
                  if (!blockedInProfile) ...<Widget>[
                    const SizedBox(height: 3),
                    Text(
                      'Not in this profile',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textQuaternary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            GlassToggle(
              value: app.enabled,
              onChanged: (_) => onToggle(),
              semanticLabel: app.name,
            ),
          ],
        ),
      ),
    );
  }
}

String _slugFor(String name) {
  final String slug = name.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-');
  final String trimmed = slug.replaceAll(RegExp(r'^-+|-+$'), '');
  return trimmed.isEmpty
      ? 'app-${DateTime.now().millisecondsSinceEpoch}'
      : trimmed;
}
