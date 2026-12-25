import 'package:dating_app/core/age/age_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 24);

  test('age before, on and after the birthday', () {
    expect(AgeCalculator.age(DateTime(2000, 12, 25), now: now), 25);
    expect(AgeCalculator.age(DateTime(2000, 12, 24), now: now), 26);
    expect(AgeCalculator.age(DateTime(2000, 12, 23), now: now), 26);
    expect(AgeCalculator.age(DateTime(1997, 4, 12), now: now), 29);
  });

  test('age on a leap day', () {
    expect(AgeCalculator.age(DateTime(2008, 2, 29), now: DateTime(2026, 2, 28)), 17);
    expect(AgeCalculator.age(DateTime(2008, 2, 29), now: DateTime(2026, 3, 1)), 18);
  });

  test('future dates never give a negative age', () {
    expect(AgeCalculator.age(DateTime(2030, 1, 1), now: now), 0);
  });

  test('18+ boundary', () {
    expect(AgeCalculator.isAdult(DateTime(2008, 12, 25), now: now), isFalse);
    expect(AgeCalculator.isAdult(DateTime(2008, 12, 24), now: now), isTrue);
    expect(AgeCalculator.age(DateTime(2008, 12, 25), now: now), 17);
  });

  test('dateForAge gives a stable adult age', () {
    for (final int years in <int>[18, 26, 31, 60]) {
      final DateTime dob = AgeCalculator.dateForAge(years, now: now);
      expect(AgeCalculator.age(dob, now: now), years);
      expect(AgeCalculator.isAdult(dob, now: now), isTrue);
    }
  });
}
