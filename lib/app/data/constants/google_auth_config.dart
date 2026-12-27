/// OAuth **client IDs** from Google Cloud Console → APIs & Services →
/// Credentials.
///
/// Client IDs are not secrets — they ship inside the app and are safe to
/// commit. Security comes from the backend verifying the ID token against
/// [serverClientId].
///
/// NEVER put a client **secret** (the value starting with `GOCSPX-`) in this
/// file, or anywhere else in the app. Mobile apps cannot keep secrets.
abstract final class GoogleAuthConfig {
  /// The **Web application** OAuth client ID.
  ///
  /// Despite the name, this is what Android sends as `serverClientId`, and it
  /// is the audience the backend checks when verifying the ID token.
  ///
  static const serverClientId =
      '737609790235-h1i7t4ogpaouiij5dren4b8sksnl7sag.apps.googleusercontent.com';

  /// The **iOS** OAuth client ID (bundle com.triptrivia.tripTrivia). Its
  /// reversed form is registered as a URL scheme in ios/Runner/Info.plist so
  /// Google can hand the sign-in back to the app; change both together.
  static const iosClientId =
      '737609790235-932au95tgmnf2vru6dqpi3skrnb6f3vt.apps.googleusercontent.com';

  /// Guard so the UI can explain the problem instead of crashing when the
  /// client IDs have not been filled in yet.
  static bool get isConfigured => serverClientId.isNotEmpty;
}
