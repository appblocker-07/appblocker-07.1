import 'package:flutter/material.dart';

import '../data/blocked_app.dart';
import '../data/daily_stat.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/theme.dart';
import '../utils/formatters.dart';
import '../widgets/page_header.dart';
import '../widgets/weekly_bars.dart';

/// Seven days of history from Hive: today's focus time and blocks, the streak,
/// the weekly bar chart and the app that reaches for your attention most.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final List<DailyStat> history = state.history;
    final List<MapEntry<AppCategory, int>> breakdown = state.categoryBreakdown;
    final BlockedApp? topApp = state.topBlockedApps.isEmpty
        ? null
        : state.topBlockedApps.first;
    final DailyStat? bestDay = history.isEmpty
        ? null
        : history.reduce(
            (DailyStat a, DailyStat b) => a.blocks >= b.blocks ? a : b,
          );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 172),
        children: <Widget>[
          const PageHeader(
            eyebrow: 'Last 7 days',
            title: 'Your attention',
            subtitle: 'Where the time went, and what was kept out of it.',
          ),
          const SizedBox(height: 24),
          Row(
            children: <Widget>[
              Expanded(
                child: _StatTile(
                  icon: Icons.timer_outlined,
                  value: formatMinutes(state.focusMinutesToday),
                  label: 'focus today',
                  tint: AppColors.success,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _StatTile(
                  icon: Icons.block_rounded,
                  value: '${state.blockedToday}',
                  label: 'blocked today',
                  tint: AppColors.blobPink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: _StatTile(
                  icon: Icons.local_fire_department_rounded,
                  value: '${state.streakDays}',
                  label: 'day streak',
                  tint: AppColors.warning,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _StatTile(
                  icon: Icons.shield_rounded,
                  value: '${state.activeAppCount}',
                  label: 'apps blocked',
                  tint: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          GlassCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text('This week', style: AppTypography.heading),
                    ),
                    Text(
                      'avg ${state.averageBlocksPerDay} · peak '
                      '${state.bestDayBlocks}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${state.blockedThisWeek} blocks kept out · '
                  '${formatMinutes(state.focusMinutesThisWeek)} focused',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
                const SizedBox(height: 20),
                WeeklyBars(history: history),
              ],
            ),
          ),
          if (topApp != null) ...<Widget>[
            const SizedBox(height: 16),
            GlassCard(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: <Widget>[
                  GlassSurface(
                    width: 44,
                    height: 44,
                    borderRadius: const BorderRadius.all(Radius.circular(14)),
                    child: Center(
                      child: Icon(
                        topApp.category.icon,
                        size: 20,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Most blocked app',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          topApp.name,
                          style: AppTypography.heading.copyWith(fontSize: 17),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        '${topApp.blockedCount}',
                        style: AppTypography.metric.copyWith(fontSize: 24),
                      ),
                      Text('blocks', style: AppTypography.caption),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          GlassCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('By category', style: AppTypography.heading),
                const SizedBox(height: 18),
                if (breakdown.isEmpty)
                  Text('No categories yet.', style: AppTypography.caption)
                else
                  for (final MapEntry<AppCategory, int> entry in breakdown)
                    _CategoryBar(
                      category: entry.key,
                      blocks: entry.value,
                      total: state.blockedThisWeek,
                    ),
              ],
            ),
          ),
          if (bestDay != null) ...<Widget>[
            const SizedBox(height: 16),
            GlassCard(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.insights_rounded,
                    size: 20,
                    color: AppColors.accentBright,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Your heaviest day was ${fullDate(bestDay.date)} with '
                      '${bestDay.blocks} blocks kept out.',
                      style: AppTypography.body,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.tint,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color tint;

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

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.category,
    required this.blocks,
    required this.total,
  });

  final AppCategory category;
  final int blocks;
  final int total;

  @override
  Widget build(BuildContext context) {
    final double fraction = total <= 0 ? 0 : blocks / total;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(category.icon, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  category.label,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text('$blocks', style: AppTypography.caption),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return Stack(
                children: <Widget>[
                  Container(
                    height: 6,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0x1FFFFFFF),
                      borderRadius: BorderRadius.all(Radius.circular(100)),
                    ),
                  ),
                  Container(
                    height: 6,
                    width: constraints.maxWidth * fraction,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.all(
                        Radius.circular(100),
                      ),
                      gradient: LinearGradient(
                        colors: <Color>[
                          category.tint.withValues(alpha: 0.95),
                          category.tint.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
