import 'package:intl/intl.dart';

class DateTimeFormatter {
  DateTimeFormatter._();

  static String friendly(DateTime dateTime) {
    final now = DateTime.now();
    // In UTC every day has 24 hours, also when the clocks change.
    final date = DateTime.utc(dateTime.year, dateTime.month, dateTime.day);
    final today = DateTime.utc(now.year, now.month, now.day);
    final time = DateFormat('h:mm a').format(dateTime);

    final dayDiff = date.difference(today).inDays;
    if (dayDiff == 0) return 'Today, $time';
    if (dayDiff == 1) return 'Tomorrow, $time';
    if (dayDiff == -1) return 'Yesterday, $time';

    return '${DateFormat('MMM d, y').format(dateTime)}, $time';
  }

  /// Calendar-day key (`yyyy-MM-dd`) used to bucket per-day data —
  /// e.g. schedule-item completions — independent of time-of-day.
  static String dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static DateTime startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Every calendar day from [start] to [end], both included. It steps by
  /// date, not by 24 hours: a day is 23 or 25 hours when the clocks change.
  static Iterable<DateTime> daysBetween(DateTime start, DateTime end) sync* {
    final last = startOfDay(end);
    for (var day = startOfDay(start);
        !day.isAfter(last);
        day = DateTime(day.year, day.month, day.day + 1)) {
      yield day;
    }
  }
}
