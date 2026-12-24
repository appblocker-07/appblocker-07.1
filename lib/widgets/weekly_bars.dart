import 'package:flutter/material.dart';

import '../data/daily_stat.dart';
import '../theme/theme.dart';
import '../utils/formatters.dart';

/// A week of blocked-opens as translucent glass bars.
///
/// The bars grow out of a glass track, so the chart still reads as glass
/// rather than as solid color blocks.
class WeeklyBars extends StatelessWidget {
  const WeeklyBars({super.key, required this.history, this.height = 150});

  /// Seven days, oldest first.
  final List<DailyStat> history;

  /// Height of the chart, labels included.
  final double height;

  @override
  Widget build(BuildContext context) {
    final int peak = history.fold<int>(
      1,
      (int best, DailyStat stat) => stat.blocks > best ? stat.blocks : best,
    );

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (final DailyStat stat in history)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  children: <Widget>[
                    Text('${stat.blocks}', style: AppTypography.caption),
                    const SizedBox(height: 6),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (
                          BuildContext context,
                          BoxConstraints constraints,
                        ) {
                          final double available = constraints.maxHeight;
                          final double barHeight = available <= 6
                              ? available
                              : (available * (stat.blocks / peak))
                                    .clamp(6.0, available)
                                    .toDouble();
                          return Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              width: double.infinity,
                              height: barHeight,
                              decoration: BoxDecoration(
                                gradient: AppColors.barGradient,
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(12),
                                ),
                                border: Border.all(
                                  color: AppColors.glassStroke,
                                  width: 1,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      weekdayShort(stat.date),
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
