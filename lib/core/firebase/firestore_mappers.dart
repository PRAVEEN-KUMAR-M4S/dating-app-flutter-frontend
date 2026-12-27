import '../../features/profile/model/profile_model.dart';
import '../age/age_calculator.dart';

/// Builds a [ProfileModel] from a profiles/{uid} document.
///
/// Public profile data has only `firstName` and `age`. For the signed-in user
/// the private `fullName` and date of birth from users/{uid} can be passed in.
ProfileModel profileFromFirestore(
  String uid,
  Map<String, dynamic> data, {
  String? fullName,
  DateTime? dateOfBirth,
}) {
  final String firstName = _string(data['firstName']).trim();
  final int age = _int(data['age']);
  final DateTime dob = dateOfBirth ?? AgeCalculator.dateForAge(age);
  final String privateName = (fullName ?? '').trim();
  final List<String> interests = data['interests'] is List
      ? (data['interests'] as List<dynamic>).whereType<String>().toList()
      : const <String>[];
  return ProfileModel(
    id: uid,
    fullName: privateName.isNotEmpty ? privateName : firstName,
    gender: _string(data['gender']),
    city: _string(data['city']),
    bio: _string(data['bio']),
    dateOfBirth: dob,
    interests: interests,
    avatarUrl: _string(data['photoUrl']),
    avatarPublicId: _string(data['photoPublicId']),
  );
}

String _string(Object? value) => value is String ? value : '';

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return 0;
}
