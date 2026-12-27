import '../../../core/age/age_calculator.dart';
import '../../../core/utils/name_utils.dart';

/// Public profile data. Used for my profile and for discover cards.
class ProfileModel {
  const ProfileModel({
    required this.id,
    required this.fullName,
    required this.gender,
    required this.city,
    required this.bio,
    required this.dateOfBirth,
    this.interests = const <String>[],
    this.avatarUrl = '',
    this.avatarPublicId = '',
  });

  final String id;
  final String fullName;
  final String gender;
  final String city;
  final String bio;
  final DateTime dateOfBirth;
  final List<String> interests;
  final String avatarUrl;
  final String avatarPublicId;

  int get age => AgeCalculator.age(dateOfBirth);

  String get firstName => NameUtils.firstName(fullName);

  /// True when every field the app needs is filled.
  bool get isComplete =>
      fullName.trim().length >= 2 &&
      gender.trim().isNotEmpty &&
      city.trim().isNotEmpty &&
      bio.trim().isNotEmpty &&
      interests.isNotEmpty;
}
