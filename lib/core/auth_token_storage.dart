import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthTokenStorage {
  AuthTokenStorage._internal();

  static final AuthTokenStorage instance = AuthTokenStorage._internal();

  final _storage = const FlutterSecureStorage();
  static const _keyToken = 'auth_token';

  Future<void> saveToken(String token) async {
    await _storage.write(key: _keyToken, value: token);
  }

  Future<String?> getToken() async {
    return _storage.read(key: _keyToken);
  }

  Future<void> clear() async {
    await _storage.delete(key: _keyToken);
  }

  Future<void> deleteToken() async {
    await _storage.delete(key: _keyToken);
  }
}


