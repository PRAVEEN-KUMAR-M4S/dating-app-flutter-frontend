/// Firestore collection names (same as the backend).
const String kUsersCollection = 'users';
const String kProfilesCollection = 'profiles';
const String kSwipesCollection = 'swipes';
const String kDecisionsCollection = 'decisions';
const String kMatchesCollection = 'matches';

/// Fixed option lists used across the app.
const List<String> kAllInterests = <String>[
  'Coffee',
  'Hiking',
  'Photography',
  'Cooking',
  'Live Music',
  'Reading',
  'Travel',
  'Yoga',
  'Art',
  'Cycling',
];

const List<String> kGenders = <String>['Man', 'Woman', 'Non-binary'];

/// A choice made on the Discover card.
enum Decision { accept, decline }
