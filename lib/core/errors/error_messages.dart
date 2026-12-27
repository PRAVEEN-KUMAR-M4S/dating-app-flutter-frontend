/// User-facing error and notice messages.
class ErrorMessages {
  ErrorMessages._();

  static const String network =
      "We couldn't reach Kindred. Check your connection and try again.";
  static const String unexpected = 'Something went wrong. Please try again.';
  static const String invalidCredentials = 'Email or password is not correct.';
  static const String emailInUse = 'An account with this email already exists.';
  static const String weakPassword = 'Choose a stronger password.';
  static const String tooManyAttempts =
      'Too many attempts. Please try again later.';
  static const String sessionExpired =
      'Your session ended. Please log in again.';
  static const String discoverLoad =
      "We couldn't load your feed right now. Please try again.";
  static const String matchesLoad =
      "We couldn't load your matches right now. Please try again.";
  static const String profileLoad =
      "We couldn't load your profile right now. Please try again.";
  static const String profileSave =
      "We couldn't save your profile. Please try again.";
  static const String decideFailed =
      "Your choice didn't go through. Please try again.";
  static const String photoPick =
      "We couldn't open your photos. Please try again.";
  static const String photoUpload =
      "We couldn't upload your photo. Please try again.";
  static const String photoUploaded = 'Photo updated';
  static const String profileSaved = 'Profile saved';
}
