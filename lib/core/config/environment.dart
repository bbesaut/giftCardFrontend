/// Build target the app was compiled for, driving which app icon is baked
/// into the build (see `AppConfig.environment`).
enum Environment {
  dev,
  staging,
  prod;

  /// Parses [value] case-insensitively, trimming whitespace.
  ///
  /// Falls back to [Environment.dev] for an empty, unknown or malformed
  /// value, so a missing or mistyped `--dart-define` never breaks the build.
  static Environment fromName(String value) {
    final normalized = value.trim().toLowerCase();
    for (final environment in Environment.values) {
      if (environment.name == normalized) {
        return environment;
      }
    }
    return Environment.dev;
  }
}
