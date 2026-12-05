import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted on-disk holder for the backend's `refresh_token` cookie value.
///
/// Backed by the platform keystore (Keychain on iOS/macOS, Keystore on
/// Android, DPAPI on Windows, libsecret on Linux) via
/// `flutter_secure_storage` — never plain `SharedPreferences`, per
/// CLAUDE.md's "DO NOT" rule on storing tokens on mobile/desktop.
///
/// Registered on every platform (including web, where it is simply never
/// written to: see [RefreshCookieInterceptor] in service_locator.dart).
class RefreshTokenStore {
  // centralize all operations about refresh token storage
  RefreshTokenStore([
    FlutterSecureStorage? storage,
  ]) // can accept an eventual FlutterSecureStorage in param
  : _storage =
           storage ??
           const FlutterSecureStorage(); // if no param, creates it himself

  static const _key = 'refresh_token'; // anme of the key we are going to store

  final FlutterSecureStorage
  _storage; // Flutter lib that stores confidential data in a secure way

  Future<String?> read() => _storage.read(key: _key);

  Future<void> save(String refreshToken) =>
      _storage.write(key: _key, value: refreshToken);

  Future<void> clear() => _storage.delete(key: _key);
}
