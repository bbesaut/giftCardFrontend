import 'environment.dart';

/// Build-time settings, injected with `--dart-define` or `--dart-define-from-file`.
///
/// Values are compiled into the bundle, so they are public: never put a secret here.
abstract final class AppConfig {
  /// Base URL of the Gift Card Service backend, without trailing slash.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: defaultApiBaseUrl,
  );

  /// Matches the backend's dev profile (served over HTTPS, see its "Dev HTTPS").
  static const String defaultApiBaseUrl = 'https://localhost:8080';

  /// Build target, drives which app icon is baked into the build.
  static final Environment environment = Environment.fromName(
    const String.fromEnvironment(
      // gets the env variable defined at the build (ex : flutter run --dart-define=ENVIRONMENT=prod) or the default one
      'ENVIRONMENT',
      defaultValue: defaultEnvironment,
    ),
  );

  /// Matches the backend-less local dev workflow (no environment selected yet).
  static const String defaultEnvironment = 'dev';
}
