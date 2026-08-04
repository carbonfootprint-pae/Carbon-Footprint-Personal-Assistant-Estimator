/// Thrown by `Firebase.initializeApp()` (or our wrapper) when the
/// `firebase_options.dart` file is the placeholder and no real
/// platform config has been provided. The `AuthGate` catches this
/// and routes the user to a friendly setup screen.
class FirebaseNotConfiguredException implements Exception {
  final String message;
  final Object? cause;

  FirebaseNotConfiguredException({
    this.message = 'Firebase is not configured. See SETUP_FIREBASE.md.',
    this.cause,
  });

  @override
  String toString() => cause == null ? 'FirebaseNotConfiguredException: $message'
                                      : 'FirebaseNotConfiguredException: $message\nCaused by: $cause';
}
