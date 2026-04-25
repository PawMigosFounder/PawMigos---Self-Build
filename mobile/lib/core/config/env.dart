/// Environment configuration resolved at build time via --dart-define.
///
/// Example:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
///
/// Defaults target a locally-running backend:
///   - Android emulator reaches host via 10.0.2.2
///   - iOS simulator / desktop reaches host via localhost
class AppEnv {
  AppEnv._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static bool get isProduction => appEnv == 'production';
}
