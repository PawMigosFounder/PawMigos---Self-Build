import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Thin wrapper around `FlutterSecureStorage` for the auth access token.
///
/// Backed by Keychain on iOS/macOS and Keystore-backed EncryptedSharedPreferences
/// on Android. Never persists plain-text tokens on disk.
///
/// Sprint-1B will add a refresh-token slot when refresh-rotation ships.
class TokenStorage {
  TokenStorage(this._storage);

  static const _accessKey = 'pawmigos.auth.access_token';

  final FlutterSecureStorage _storage;

  Future<String?> readAccessToken() => _storage.read(key: _accessKey);

  Future<void> writeAccessToken(String token) =>
      _storage.write(key: _accessKey, value: token);

  Future<void> clear() => _storage.delete(key: _accessKey);
}

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  // Android options: prefer EncryptedSharedPreferences so tokens survive
  // Keystore wipes in some OEM firmware edge cases; still encrypted at rest.
  return TokenStorage(
    const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ),
  );
});
