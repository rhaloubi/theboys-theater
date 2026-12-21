import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Session token lives in the Android Keystore / iOS Keychain, never in plain prefs.
class TokenStore {
  static const _key = 'tbt_session_token';
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  String? _cached;

  String? get current => _cached;

  Future<String?> read() async => _cached = await _storage.read(key: _key);

  Future<void> write(String token) async {
    _cached = token;
    await _storage.write(key: _key, value: token);
  }

  Future<void> clear() async {
    _cached = null;
    await _storage.delete(key: _key);
  }
}
