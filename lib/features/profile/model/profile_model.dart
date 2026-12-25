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
  });

  final String id;
  final String fullName;
  final String gender;
  final String city;
  final String bio;
  final DateTime dateOfBirth;
  final List<String> interests;
  final String avatarUrl;

  int get age => AgeCalculator.age(dateOfBirth);

  String get firstName => NameUtils.firstName(fullName);

  String get initials => NameUtils.initials(fullName);

  /// True when every field the app needs is filled.
  bool get isComplete =>
      fullName.trim().length >= 2 &&
      gender.trim().isNotEmpty &&
      city.trim().isNotEmpty &&
      bio.trim().isNotEmpty &&
      interests.isNotEmpty;

  ProfileModel copyWith({
    String? fullName,
    String? gender,
    String? city,
    String? bio,
    DateTime? dateOfBirth,
    List<String>? interests,
    String? avatarUrl,
  }) {
    return ProfileModel(
      id: id,
      fullName: fullName ?? this.fullName,
      gender: gender ?? this.gender,
      city: city ?? this.city,
      bio: bio ?? this.bio,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      interests: interests ?? this.interests,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'fullName': fullName,
    'gender': gender,
    'city': city,
    'bio': bio,
    'dateOfBirth': dateOfBirth.toIso8601String(),
    'interests': interests,
    'avatarUrl': avatarUrl,
  };

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      gender: json['gender'] as String? ?? '',
      city: json['city'] as String? ?? '',
      bio: json['bio'] as String? ?? '',
      dateOfBirth:
          DateTime.tryParse(json['dateOfBirth'] as String? ?? '') ??
          DateTime(2000, 1, 1),
      interests: (json['interests'] as List<dynamic>? ?? const <dynamic>[])
          .map((dynamic e) => e.toString())
          .toList(),
      avatarUrl: json['avatarUrl'] as String? ?? '',
    );
  }
}
