/// Small date and duration helpers.
///
/// FocusGuard only shows short English labels, so a full `intl` dependency
/// would be overkill.
library;

const List<String> _weekdayShortNames = <String>[
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> _weekdayLongNames = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _monthShortNames = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _monthNames = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// `Wed` for a Wednesday.
String weekdayShort(DateTime date) => _weekdayShortNames[date.weekday - 1];

/// `Wednesday, 24 December`.
String fullDate(DateTime date) =>
    '${_weekdayLongNames[date.weekday - 1]}, ${date.day} '
    '${_monthNames[date.month - 1]}';

/// `Wed, 24 Dec` — the compact form used in the home-screen glass pill.
String shortDate(DateTime date) =>
    '${_weekdayShortNames[date.weekday - 1]}, ${date.day} '
    '${_monthShortNames[date.month - 1]}';

/// `00:00:00` — the focus timer readout.
String formatHms(Duration duration) {
  final int totalSeconds =
      duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final int hours = totalSeconds ~/ 3600;
  final int minutes = (totalSeconds % 3600) ~/ 60;
  final int seconds = totalSeconds % 60;
  return '${hours.toString().padLeft(2, '0')}:'
      '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}

/// `45 min`, `2h`, `2h 15m`.
String formatMinutes(int minutes) {
  if (minutes < 60) {
    return '$minutes min';
  }
  final int hours = minutes ~/ 60;
  final int rest = minutes % 60;
  return rest == 0 ? '${hours}h' : '${hours}h ${rest}m';
}

/// `24:00` style countdown from a number of seconds.
String formatClock(int totalSeconds) {
  final int safe = totalSeconds < 0 ? 0 : totalSeconds;
  final int minutes = safe ~/ 60;
  final int seconds = safe % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}
