/// Private account data. Never shown on public cards.
class PrivateUserModel {
  const PrivateUserModel({required this.id, this.dateOfBirth});

  final String id;

  /// Null when signup stopped before the date of birth was saved.
  final DateTime? dateOfBirth;

  bool get needsDateOfBirth => dateOfBirth == null;
}
