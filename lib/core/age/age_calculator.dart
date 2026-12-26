/// Age rules for Kindred (18+ only).
class AgeCalculator {
  AgeCalculator._();

  static const int minimumAge = 18;

  /// Full years between [dob] and [now].
  static int age(DateTime dob, {DateTime? now}) {
    final DateTime today = now ?? DateTime.now();
    int years = today.year - dob.year;
    final bool beforeBirthday =
        today.month < dob.month ||
        (today.month == dob.month && today.day < dob.day);
    if (beforeBirthday) years--;
    return years < 0 ? 0 : years;
  }

  static bool isAtLeast(DateTime dob, int years, {DateTime? now}) {
    return age(dob, now: now) >= years;
  }

  static bool isAdult(DateTime dob, {DateTime? now}) {
    return isAtLeast(dob, minimumAge, now: now);
  }

  /// A date of birth that gives exactly [years] today.
  /// Used when the backend provides only an age.
  static DateTime dateForAge(int years, {DateTime? now}) {
    final DateTime today = now ?? DateTime.now();
    return DateTime(today.year - years, 1, 1);
  }
}
