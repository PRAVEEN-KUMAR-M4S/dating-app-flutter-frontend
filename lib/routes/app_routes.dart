/// Named routes for Kindred.
abstract final class Routes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String completeSignup = '/complete-signup';
  static const String home = '/home';

  /// Home with a specific bottom navigation tab (0 Discover, 1 Matches, 2 Profile).
  static String homeTab(int index) => '$home?tab=$index';
}
