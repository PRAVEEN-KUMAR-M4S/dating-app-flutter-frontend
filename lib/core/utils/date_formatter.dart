/// Small date formatters (no intl dependency).
class DateFormatter {
  DateFormatter._();

  static const List<String> _months = <String>[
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

  /// Label for a match card, e.g. "Just now", "Today" or "Dec 22".
  static String matchDate(DateTime date, {DateTime? now}) {
    final DateTime today = now ?? DateTime.now();
    final Duration diff = today.difference(date);
    if (!diff.isNegative && diff.inMinutes < 1) return 'Just now';
    if (date.year == today.year &&
        date.month == today.month &&
        date.day == today.day) {
      return 'Today';
    }
    if (date.year == today.year) {
      return '${_months[date.month - 1]} ${date.day}';
    }
    return '${_months[date.month - 1]} ${date.day}, ${date.year}';
  }

  /// e.g. "12 Apr 1997".
  static String shortDate(DateTime date) {
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }
}
