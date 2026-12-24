import 'package:flutter/foundation.dart';

/// One day of FocusGuard history.
@immutable
class DailyStat {
  const DailyStat({
    required this.date,
    required this.blocks,
    required this.focusMinutes,
  });

  /// Rebuilds a day from its JSON form.
  factory DailyStat.fromJson(Map<String, dynamic> json) {
    return DailyStat(
      date:
          DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      blocks: (json['blocks'] as num?)?.toInt() ?? 0,
      focusMinutes: (json['focusMinutes'] as num?)?.toInt() ?? 0,
    );
  }

  /// The calendar day this entry describes.
  final DateTime date;

  /// Blocked opens on that day.
  final int blocks;

  /// Minutes of focus logged on that day.
  final int focusMinutes;

  /// Copy with different totals.
  DailyStat copyWith({int? blocks, int? focusMinutes}) {
    return DailyStat(
      date: date,
      blocks: blocks ?? this.blocks,
      focusMinutes: focusMinutes ?? this.focusMinutes,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'date': date.toIso8601String(),
    'blocks': blocks,
    'focusMinutes': focusMinutes,
  };
}
