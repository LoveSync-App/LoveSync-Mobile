import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lovesync_mobile/core/storage/auth_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lưu trữ JWT access/refresh token và userId bằng FlutterSecureStorage,
/// tự động migrate dữ liệu plaintext cũ từ SharedPreferences và xóa bản plaintext.
class SecureAuthStorage implements AuthStorage {
  SecureAuthStorage({
    FlutterSecureStorage? secureStorage,
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  final FlutterSecureStorage _secureStorage;
  final Future<SharedPreferences> Function() _preferencesProvider;

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';

  Future<void>? _migrationFuture;

  Future<void> _ensureMigrated() {
    return _migrationFuture ??= _migrateLegacySharedPreferences();
  }

  Future<void> _migrateLegacySharedPreferences() async {
    try {
      final prefs = await _preferencesProvider();
      for (final key in const [_accessTokenKey, _refreshTokenKey, _userIdKey]) {
        final legacyValue = prefs.getString(key);
        if (legacyValue != null && legacyValue.isNotEmpty) {
          final existingSecure = await _secureStorage.read(key: key);
          if (existingSecure == null || existingSecure.isEmpty) {
            await _secureStorage.write(key: key, value: legacyValue);
          }
          await prefs.remove(key);
        }
      }
    } catch (_) {
      // Không chặn khởi động app nếu SharedPreferences không khả dụng.
    }
  }

  @override
  Future<void> deleteAccessToken() async {
    await _ensureMigrated();
    await _secureStorage.delete(key: _accessTokenKey);
  }

  @override
  Future<void> deleteRefreshToken() async {
    await _ensureMigrated();
    await _secureStorage.delete(key: _refreshTokenKey);
  }

  @override
  Future<void> deleteUserId() async {
    await _ensureMigrated();
    await _secureStorage.delete(key: _userIdKey);
  }

  @override
  Future<String?> readAccessToken() async {
    await _ensureMigrated();
    return _secureStorage.read(key: _accessTokenKey);
  }

  @override
  Future<String?> readRefreshToken() async {
    await _ensureMigrated();
    return _secureStorage.read(key: _refreshTokenKey);
  }

  @override
  Future<String?> readUserId() async {
    await _ensureMigrated();
    return _secureStorage.read(key: _userIdKey);
  }

  @override
  Future<void> saveAccessToken(String value) async {
    await _ensureMigrated();
    await _secureStorage.write(key: _accessTokenKey, value: value);
  }

  @override
  Future<void> saveRefreshToken(String value) async {
    await _ensureMigrated();
    await _secureStorage.write(key: _refreshTokenKey, value: value);
  }

  @override
  Future<void> saveUserId(String value) async {
    await _ensureMigrated();
    await _secureStorage.write(key: _userIdKey, value: value);
  }
}
