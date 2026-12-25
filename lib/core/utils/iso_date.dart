/// Date-only helpers for the "YYYY-MM-DD" format used by the backend.
class IsoDate {
  IsoDate._();

  static final RegExp _pattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// Formats the local calendar date as "YYYY-MM-DD".
  static String format(DateTime date) {
    final String year = date.year.toString().padLeft(4, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Parses "YYYY-MM-DD" as a local date. Returns null for anything else.
  static DateTime? parse(String? raw) {
    if (raw == null) return null;
    final RegExpMatch? match = _pattern.firstMatch(raw.trim());
    if (match == null) return null;
    final int? year = int.tryParse(match.group(1)!);
    final int? month = int.tryParse(match.group(2)!);
    final int? day = int.tryParse(match.group(3)!);
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final DateTime date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }
}
