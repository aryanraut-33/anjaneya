/// Lightweight zero-dependency date & number formatting matching the locked
/// Figma `anjaneya_final` typography (`SUN, DEC 6`, `Dec 6`, `4,280 kg`).
abstract final class AnjaneyaFormatters {
  static const List<String> _shortWeekdays = [
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
    'SUN',
  ];

  static const List<String> _weekdayInitials = [
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  static const List<String> _shortMonthsUpper = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  static const List<String> _shortMonthsTitle = [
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

  /// e.g. `SUN, DEC 6`
  static String upperWeekdayMonthDay(DateTime date) {
    final wd = _shortWeekdays[date.weekday - 1];
    final m = _shortMonthsUpper[date.month - 1];
    return '$wd, $m ${date.day}';
  }

  /// e.g. `Dec 6`
  static String shortMonthDay(DateTime date) {
    final m = _shortMonthsTitle[date.month - 1];
    return '$m ${date.day}';
  }

  /// e.g. `Dec 2026`
  static String shortMonthYear(DateTime date) {
    final m = _shortMonthsTitle[date.month - 1];
    return '$m ${date.year}';
  }

  static String weekdayInitial(int weekday) =>
      _weekdayInitials[(weekday - 1).clamp(0, 6)];

  /// Formats an integer with comma thousands separators (`4280` -> `4,280`).
  static String wholeWithCommas(num value) {
    final rounded = value.round();
    final negative = rounded < 0;
    final digits = rounded.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buf.write(',');
      }
      buf.write(digits[i]);
    }
    return negative ? '-$buf' : buf.toString();
  }

  /// Formats decimal kg cleanly (`12.5` -> `12.5`, `60.0` -> `60`).
  static String compactNumber(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(1);
  }

  /// Formats seconds into `MM:SS` (`75` -> `01:15`, `100` -> `01:40`).
  static String mmSs(int totalSeconds) {
    final clamped = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = (clamped ~/ 60).toString().padLeft(2, '0');
    final secs = (clamped % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }
}
