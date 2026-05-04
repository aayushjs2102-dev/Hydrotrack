import 'package:intl/intl.dart';

/// Date-related utility functions.
class DateHelpers {
  DateHelpers._();

  /// Returns a DateTime representing the start of the given day (midnight).
  static DateTime startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Returns a DateTime representing the end of the given day (23:59:59).
  static DateTime endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

  /// Returns the start of the ISO week (Monday) for the given date.
  static DateTime startOfWeek(DateTime date) {
    final diff = date.weekday - DateTime.monday;
    return startOfDay(date.subtract(Duration(days: diff)));
  }

  /// Returns the end of the ISO week (Sunday) for the given date.
  static DateTime endOfWeek(DateTime date) {
    final start = startOfWeek(date);
    return endOfDay(start.add(const Duration(days: 6)));
  }

  /// Returns the first day of the month.
  static DateTime startOfMonth(DateTime date) =>
      DateTime(date.year, date.month, 1);

  /// Returns the last day of the month.
  static DateTime endOfMonth(DateTime date) =>
      DateTime(date.year, date.month + 1, 0, 23, 59, 59, 999);

  /// Returns the number of days in the month.
  static int daysInMonth(DateTime date) =>
      DateTime(date.year, date.month + 1, 0).day;

  /// Is the date today?
  static bool isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  /// Is the date the same day as another?
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Format time as "08:30 AM".
  static String formatTime(DateTime date) => DateFormat('hh:mm a').format(date);

  /// Format date as "July 20".
  static String formatDate(DateTime date) => DateFormat('MMMM d').format(date);

  /// Format date as "Jul 20".
  static String formatShortDate(DateTime date) =>
      DateFormat('MMM d').format(date);

  /// Format as "July 2026".
  static String formatMonthYear(DateTime date) =>
      DateFormat('MMMM yyyy').format(date);

  /// Day-of-week abbreviation (M, T, W, T, F, S, S).
  static String dayAbbreviation(int weekday) {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return days[weekday - 1];
  }

  /// Full day name.
  static String dayName(int weekday) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[weekday - 1];
  }
}
