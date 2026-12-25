import '../../../core/utils/date_formatter.dart';
import '../../profile/model/profile_model.dart';

/// A mutual like between me and another profile.
class MatchModel {
  const MatchModel({required this.profile, required this.matchedAt});

  final ProfileModel profile;
  final DateTime matchedAt;

  String get id => profile.id;
  String get firstName => profile.firstName;
  int get age => profile.age;
  String get city => profile.city;
  String get avatarUrl => profile.avatarUrl;

  String matchedLabel({DateTime? now}) =>
      DateFormatter.matchDate(matchedAt, now: now);
}
