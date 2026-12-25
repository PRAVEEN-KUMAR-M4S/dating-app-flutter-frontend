import 'package:dating_app/core/validators/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 24);

  group('Validators.email', () {
    test('rejects empty and malformed values', () {
      expect(Validators.email(null), 'Enter your email address.');
      expect(Validators.email('   '), 'Enter your email address.');
      expect(Validators.email('arjun'), isNotNull);
      expect(Validators.email('arjun@'), isNotNull);
      expect(Validators.email('arjun@example'), isNotNull);
      expect(Validators.email('ar jun@example.com'), isNotNull);
    });

    test('accepts a normal email', () {
      expect(Validators.email('arjun@example.com'), isNull);
      expect(Validators.email('  priya.s@mail.co.in  '), isNull);
    });
  });

  group('Validators passwords', () {
    test('login password needs 6 characters', () {
      expect(Validators.loginPassword(''), 'Enter your password.');
      expect(Validators.loginPassword('12345'), isNotNull);
      expect(Validators.loginPassword('123456'), isNull);
    });

    test('register password needs 8 characters', () {
      expect(Validators.registerPassword(''), 'Choose a password.');
      expect(Validators.registerPassword('1234567'), isNotNull);
      expect(Validators.registerPassword('12345678'), isNull);
    });
  });

  group('Validators.dateOfBirth', () {
    test('requires a date', () {
      expect(
        Validators.dateOfBirth(null, now: now),
        'Pick your date of birth to confirm you are 18+.',
      );
    });

    test('rejects a future date', () {
      final DateTime future = DateTime(2027, 1, 1);
      expect(Validators.dateOfBirth(future, now: now), isNotNull);
    });

    test('rejects under 18', () {
      final DateTime almost18 = DateTime(2009, 1, 2);
      expect(
        Validators.dateOfBirth(almost18, now: now),
        'Kindred is strictly 18+ only. Please enter a valid adult date.',
      );
    });

    test('accepts exactly 18 today', () {
      expect(Validators.dateOfBirth(DateTime(2008, 12, 24), now: now), isNull);
    });

    test('rejects an impossible old date', () {
      expect(Validators.dateOfBirth(DateTime(1900, 1, 1), now: now), isNotNull);
    });
  });

  group('Validators profile fields', () {
    test('full name', () {
      expect(Validators.fullName(''), isNotNull);
      expect(Validators.fullName('A'), isNotNull);
      expect(Validators.fullName('Arjun Nair'), isNull);
    });

    test('gender', () {
      expect(Validators.gender(''), isNotNull);
      expect(Validators.gender('Man'), isNull);
    });

    test('city', () {
      expect(Validators.city('  '), isNotNull);
      expect(Validators.city('Kochi'), isNull);
    });

    test('bio', () {
      expect(Validators.bio(''), isNotNull);
      expect(Validators.bio('a' * 161), isNotNull);
      expect(Validators.bio('Hello there'), isNull);
    });

    test('interests', () {
      expect(Validators.interests(<String>[]), isNotNull);
      expect(Validators.interests(<String>['Coffee']), isNull);
    });
  });
}
