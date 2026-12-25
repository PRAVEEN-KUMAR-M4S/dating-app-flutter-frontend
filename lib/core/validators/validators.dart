import '../age/age_calculator.dart';

/// Form validators. Each method returns null when the value is valid.
class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? email(String? raw) {
    final String value = (raw ?? '').trim();
    if (value.isEmpty) return 'Enter your email address.';
    if (!_emailRegex.hasMatch(value)) {
      return 'Enter a valid email address like you@example.com.';
    }
    return null;
  }

  static String? loginPassword(String? raw) {
    final String value = raw ?? '';
    if (value.isEmpty) return 'Enter your password.';
    if (value.length < 6) {
      return 'Use at least 6 characters for your password.';
    }
    return null;
  }

  static String? registerPassword(String? raw) {
    final String value = raw ?? '';
    if (value.isEmpty) return 'Choose a password.';
    if (value.length < 8) {
      return 'Use at least 8 characters to keep your account secure.';
    }
    return null;
  }

  static String? dateOfBirth(DateTime? dob, {DateTime? now}) {
    final DateTime today = now ?? DateTime.now();
    if (dob == null) {
      return 'Pick your date of birth to confirm you are 18+.';
    }
    if (dob.isAfter(today)) {
      return 'Date of birth cannot be in the future.';
    }
    final int years = AgeCalculator.age(dob, now: today);
    if (years > 110) return 'Enter a valid date of birth.';
    if (years < AgeCalculator.minimumAge) {
      return 'Kindred is strictly 18+ only. Please enter a valid adult date.';
    }
    return null;
  }

  static String? fullName(String? raw) {
    final String value = (raw ?? '').trim();
    if (value.isEmpty) return 'Enter your full name.';
    if (value.length < 2) return 'Your name is too short.';
    if (value.length > 80) return 'Keep your name under 80 characters.';
    return null;
  }

  static String? gender(String? raw) {
    if ((raw ?? '').trim().isEmpty) return 'Choose a gender.';
    return null;
  }

  static String? city(String? raw) {
    final String value = (raw ?? '').trim();
    if (value.isEmpty) return 'Enter your city.';
    if (value.length < 2) return 'Enter a valid city name.';
    if (value.length > 60) return 'Keep your city name under 60 characters.';
    return null;
  }

  static String? bio(String? raw) {
    final String value = (raw ?? '').trim();
    if (value.isEmpty) return 'Write a short bio.';
    if (value.length > 160) return 'Keep your bio under 160 characters.';
    return null;
  }

  static String? interests(List<String> selected) {
    if (selected.isEmpty) return 'Pick at least one interest.';
    return null;
  }
}
