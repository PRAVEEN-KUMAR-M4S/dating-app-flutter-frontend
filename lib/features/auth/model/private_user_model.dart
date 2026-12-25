/// Private account data. Never shown on public cards.
class PrivateUserModel {
  const PrivateUserModel({
    required this.id,
    required this.email,
    required this.createdAt,
    this.dateOfBirth,
  });

  final String id;
  final String email;

  /// Null when signup stopped before the date of birth was saved.
  final DateTime? dateOfBirth;
  final DateTime createdAt;

  bool get needsDateOfBirth => dateOfBirth == null;

  PrivateUserModel copyWith({DateTime? dateOfBirth}) {
    return PrivateUserModel(
      id: id,
      email: email,
      createdAt: createdAt,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'email': email,
    'dateOfBirth': dateOfBirth?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
  };

  factory PrivateUserModel.fromJson(Map<String, dynamic> json) {
    return PrivateUserModel(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      dateOfBirth: DateTime.tryParse(json['dateOfBirth'] as String? ?? ''),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
