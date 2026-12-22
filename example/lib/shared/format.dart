const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// A clock time such as `9:41 AM`.
String clockTime(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${time.hour < 12 ? 'AM' : 'PM'}';
}

/// A list timestamp: the time today, then Yesterday, a weekday, or a date.
String listTime(DateTime time, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(time.year, time.month, time.day);
  final days = today.difference(day).inDays;
  if (days <= 0) return clockTime(time);
  if (days == 1) return 'Yesterday';
  if (days < 7) return _weekdays[time.weekday - 1];
  return '${time.month}/${time.day}/${time.year % 100}';
}

/// A whole number, such as `40`.
String asWhole(double value) => value.round().toString();

/// One decimal, such as `1.5`.
String asTenths(double value) => value.toStringAsFixed(1);

/// A fraction as a percentage, such as `62%`.
String asPercent(double value) => '${(value * 100).round()}%';

/// A length, such as `24 pt`.
String asPoints(double value) => '${value.round()} pt';

/// [text] with its first letter in upper case.
String capitalized(String text) =>
    '${text[0].toUpperCase()}${text.substring(1)}';
