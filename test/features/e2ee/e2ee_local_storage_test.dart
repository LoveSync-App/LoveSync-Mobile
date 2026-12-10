import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovesync_mobile/features/e2ee/data/datasources/e2ee_local_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('readPublicKeyJson returns only public key JWK and never private key', () async {
    final storage = E2eeLocalStorage();
    const userId = 'user-123';
    final privateJwk = jsonEncode({
      'kty': 'RSA',
      'n': 'modulus-value',
      'e': 'AQAB',
      'd': 'secret-private-exponent',
      'p': 'secret-prime-p',
      'q': 'secret-prime-q',
    });
    final publicJwk = jsonEncode({
      'kty': 'RSA',
      'n': 'modulus-value',
      'e': 'AQAB',
    });

    await storage.saveLocalKeys(
      userId: userId,
      privateKeyJson: privateJwk,
      publicKeyJson: publicJwk,
      keyVersion: 1,
    );

    final readPublic = await storage.readPublicKeyJson(userId);
    final readPrivate = await storage.readPrivateKeyJson(userId);

    expect(readPublic, equals(publicJwk));
    expect(readPrivate, equals(privateJwk));

    final decodedPublic = jsonDecode(readPublic!) as Map<String, dynamic>;
    expect(decodedPublic.containsKey('d'), isFalse);
    expect(decodedPublic.containsKey('p'), isFalse);
    expect(decodedPublic.containsKey('q'), isFalse);
  });

  test('readPublicKeyJson returns null when only private key exists', () async {
    FlutterSecureStorage.setMockInitialValues({
      'e2ee_private_key_json_user-999': '{"d":"secret"}',
    });
    final storage = E2eeLocalStorage();

    expect(await storage.readPrivateKeyJson('user-999'), isNotNull);
    expect(await storage.readPublicKeyJson('user-999'), isNull);
  });
}
