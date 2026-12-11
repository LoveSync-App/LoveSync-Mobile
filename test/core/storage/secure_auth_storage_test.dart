import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovesync_mobile/core/storage/impl/secure_auth_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('migrates legacy SharedPreferences tokens and deletes plaintext keys', () async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'access_token': 'legacy-access',
      'refresh_token': 'legacy-refresh',
      'user_id': 'user-42',
    });

    final storage = SecureAuthStorage();

    expect(await storage.readAccessToken(), equals('legacy-access'));
    expect(await storage.readRefreshToken(), equals('legacy-refresh'));
    expect(await storage.readUserId(), equals('user-42'));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('access_token'), isNull);
    expect(prefs.getString('refresh_token'), isNull);
    expect(prefs.getString('user_id'), isNull);
  });

  test('saves and deletes tokens cleanly in FlutterSecureStorage', () async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});

    final storage = SecureAuthStorage();
    await storage.saveAccessToken('new-access');
    await storage.saveRefreshToken('new-refresh');
    await storage.saveUserId('user-99');

    expect(await storage.readAccessToken(), equals('new-access'));
    expect(await storage.readRefreshToken(), equals('new-refresh'));
    expect(await storage.readUserId(), equals('user-99'));

    await storage.deleteAccessToken();
    await storage.deleteRefreshToken();
    await storage.deleteUserId();

    expect(await storage.readAccessToken(), isNull);
    expect(await storage.readRefreshToken(), isNull);
    expect(await storage.readUserId(), isNull);
  });
}
