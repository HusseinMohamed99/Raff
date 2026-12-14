/// Compile-time configuration, supplied exclusively via `--dart-define`.
///
/// No secret value is ever committed to the repository. Every define is
/// optional: with none of them present the app runs fully offline-first —
/// Firebase/Remote Config and Sentry simply stay disabled, and only the
/// Google Books feed needs its key to load books.
///
/// Example:
/// ```bash
/// flutter run \
///   --dart-define=GOOGLE_BOOKS_API_KEY=<key> \
///   --dart-define=SENTRY_DSN=<dsn> \
///   --dart-define=FIREBASE_API_KEY=<key> \
///   --dart-define=FIREBASE_APP_ID=<app-id> \
///   --dart-define=FIREBASE_MESSAGING_SENDER_ID=<sender-id> \
///   --dart-define=FIREBASE_PROJECT_ID=raff-cc603
/// ```
abstract final class AppConfig {
  /// Keep in sync with `version:` in pubspec.yaml (currently 2.10.2+26).
  /// `package_info_plus` is not an approved direct dependency, so the
  /// force-update gate compares against this constant instead.
  static const String appVersion = '2.10.2';
  static const String appBuildNumber = '26';

  /// Public privacy policy, in Raff's own Night Shelf identity.
  static const String privacyPolicyUrl =
      'https://husseinmohamed99.github.io/privacy/raff/';

  static const String googleBooksApiKey = String.fromEnvironment(
    'GOOGLE_BOOKS_API_KEY',
  );

  static const String sentryDsn = String.fromEnvironment('SENTRY_DSN');

  /// Deployment environment reported to Sentry (`production` by default).
  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'production',
  );

  static const String firebaseApiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
  );
  static const String firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String firebaseMessagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );

  /// The Firebase project id is not a secret, so it has a safe default.
  static const String firebaseProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'raff-cc603',
  );
  static const String firebaseStorageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );

  static bool get isSentryConfigured => isSentryConfiguredFor(sentryDsn);

  static bool get isFirebaseConfigured => isFirebaseConfiguredFor(
    apiKey: firebaseApiKey,
    appId: firebaseAppId,
    messagingSenderId: firebaseMessagingSenderId,
    projectId: firebaseProjectId,
  );

  /// Pure guard, split out so it can be unit-tested without defines.
  static bool isSentryConfiguredFor(String dsn) => dsn.trim().isNotEmpty;

  /// Firebase needs all four identifiers; the storage bucket is optional
  /// (only required by Firebase Storage, which Raff does not use).
  static bool isFirebaseConfiguredFor({
    required String apiKey,
    required String appId,
    required String messagingSenderId,
    required String projectId,
  }) {
    return apiKey.trim().isNotEmpty &&
        appId.trim().isNotEmpty &&
        messagingSenderId.trim().isNotEmpty &&
        projectId.trim().isNotEmpty;
  }
}
