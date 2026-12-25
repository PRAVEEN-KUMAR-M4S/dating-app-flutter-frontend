/// Seed data for the fake backend: 2 test accounts and 8 adult profiles.
library;

import '../../features/profile/model/profile_model.dart';
import '../age/age_calculator.dart';
import '../constants/app_constants.dart';

class FakeAccount {
  const FakeAccount({
    required this.id,
    required this.email,
    required this.password,
    required this.dateOfBirth,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String password;
  final DateTime? dateOfBirth;
  final DateTime createdAt;

  FakeAccount copyWith({DateTime? dateOfBirth}) {
    return FakeAccount(
      id: id,
      email: email,
      password: password,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'email': email,
    'password': password,
    'dateOfBirth': dateOfBirth?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
  };

  factory FakeAccount.fromJson(Map<String, dynamic> json) {
    return FakeAccount(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      password: json['password'] as String? ?? '',
      dateOfBirth: DateTime.tryParse(json['dateOfBirth'] as String? ?? ''),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class FakeSeedData {
  FakeSeedData._();

  static const String testPassword = 'password123';

  /// Profiles that already accepted me (simulated backend state).
  static const Set<String> acceptedMeIds = <String>{
    'p_maya',
    'p_ananya',
    'p_kabir',
    'p_nisha',
    'p_dev',
    'p_tara',
  };

  static const List<String> _testEmails = <String>[
    'arjun@example.com',
    'priya@example.com',
  ];

  static bool isTestEmail(String email) =>
      _testEmails.contains(email.trim().toLowerCase());

  static List<FakeAccount> accounts(DateTime now) {
    return <FakeAccount>[
      FakeAccount(
        id: 'u_arjun',
        email: 'arjun@example.com',
        password: testPassword,
        dateOfBirth: DateTime(1997, 4, 12),
        createdAt: now,
      ),
      FakeAccount(
        id: 'u_priya',
        email: 'priya@example.com',
        password: testPassword,
        dateOfBirth: DateTime(1995, 9, 3),
        createdAt: now,
      ),
    ];
  }

  static List<ProfileModel> profiles(DateTime now) {
    return <ProfileModel>[
      ProfileModel(
        id: 'u_arjun',
        fullName: 'Arjun Nair',
        gender: 'Man',
        city: 'Kochi',
        bio:
            'Architect who loves weekend filter-coffee hunts, coastal drives, '
            'and indie film nights.',
        dateOfBirth: DateTime(1997, 4, 12),
        interests: const <String>['Coffee', 'Photography', 'Travel', 'Live Music'],
        avatarUrl: 'https://placehold.co/240x240/3D2352/FFF8F3?text=AN',
      ),
      ProfileModel(
        id: 'u_priya',
        fullName: 'Priya Sharma',
        gender: 'Woman',
        city: 'Bengaluru',
        bio:
            'Product designer, weekend baker, and art gallery wanderer '
            'looking for good conversation.',
        dateOfBirth: DateTime(1995, 9, 3),
        interests: const <String>['Reading', 'Art', 'Coffee', 'Yoga'],
        avatarUrl: 'https://placehold.co/240x240/3D2352/FFF8F3?text=PS',
      ),
    ];
  }

  /// Decisions seeded for the first test account so Matches has content.
  /// Map of profileId -> days ago the decision was made.
  static const Map<String, int> seededDecisionsForArjun = <String, int>{
    'p_nisha': 2,
    'p_dev': 4,
    'p_tara': 6,
  };

  static List<ProfileModel> candidates(DateTime now) {
    ProfileModel make({
      required String id,
      required String name,
      required int age,
      required String city,
      required List<String> interests,
      required String palette,
      required String label,
      required String bio,
    }) {
      return ProfileModel(
        id: id,
        fullName: name,
        gender: '',
        city: city,
        bio: bio,
        dateOfBirth: AgeCalculator.dateForAge(age, now: now),
        interests: interests,
        avatarUrl: 'https://placehold.co/400x520/$palette/3D2352?text=$label',
      );
    }

    return <ProfileModel>[
      make(
        id: 'p_maya',
        name: 'Maya',
        age: 27,
        city: 'Kochi',
        interests: <String>['Coffee', 'Hiking', 'Art'],
        palette: 'F6C5BE',
        label: 'Maya%2C+27',
        bio: 'Marine biologist who sketches fish and drinks too much coffee.',
      ),
      make(
        id: 'p_rohan',
        name: 'Rohan',
        age: 30,
        city: 'Bengaluru',
        interests: <String>['Cooking', 'Cycling', 'Travel'],
        palette: 'D7CBE6',
        label: 'Rohan%2C+30',
        bio: 'Chef by day, cycle explorer by weekend.',
      ),
      make(
        id: 'p_ananya',
        name: 'Ananya',
        age: 26,
        city: 'Mysuru',
        interests: <String>['Yoga', 'Reading', 'Photography'],
        palette: 'FFE0D1',
        label: 'Ananya%2C+26',
        bio: 'Teaches yoga, collects second-hand novels, shoots film.',
      ),
      make(
        id: 'p_kabir',
        name: 'Kabir',
        age: 31,
        city: 'Chennai',
        interests: <String>['Live Music', 'Coffee', 'Cooking'],
        palette: 'E8DDF2',
        label: 'Kabir%2C+31',
        bio: 'Guitarist in a local band. Always up for a gig or a good meal.',
      ),
      make(
        id: 'p_meera',
        name: 'Meera',
        age: 28,
        city: 'Coimbatore',
        interests: <String>['Travel', 'Art', 'Hiking'],
        palette: 'FBD3D3',
        label: 'Meera%2C+28',
        bio: 'Museum tour guide planning the next hill trek.',
      ),
      make(
        id: 'p_nisha',
        name: 'Nisha',
        age: 28,
        city: 'Kochi',
        interests: <String>['Coffee', 'Reading', 'Travel'],
        palette: 'F6C5BE',
        label: 'Nisha%2C+28',
        bio: 'Journalist. Reads three papers before breakfast.',
      ),
      make(
        id: 'p_dev',
        name: 'Dev',
        age: 29,
        city: 'Thrissur',
        interests: <String>['Cycling', 'Live Music', 'Cooking'],
        palette: 'D7CBE6',
        label: 'Dev%2C+29',
        bio: 'Sound engineer who cooks for friends every Friday.',
      ),
      make(
        id: 'p_tara',
        name: 'Tara',
        age: 26,
        city: 'Bengaluru',
        interests: <String>['Art', 'Yoga', 'Photography'],
        palette: 'FFE0D1',
        label: 'Tara%2C+26',
        bio: 'Illustrator with a soft spot for sunrise photos.',
      ),
    ];
  }

  /// Guard so every seeded candidate uses known interests.
  static bool get seedsAreValid => candidates(DateTime.now()).every(
    (ProfileModel p) => p.interests.every(kAllInterests.contains),
  );
}
