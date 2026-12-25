/// A one-shot message for the UI (snackbars, notices).
/// Each message gets a new id so repeated texts still fire.
class UiMessage {
  const UiMessage(this.id, this.text);

  final int id;
  final String text;
}
