import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lovesync_mobile/core/notifications/background_fcm_handler.dart';
import 'package:lovesync_mobile/core/storage/auth_storage.dart';
import 'package:lovesync_mobile/features/e2ee/data/datasources/e2ee_local_storage.dart';
import 'package:lovesync_mobile/features/e2ee/domain/entities/e2ee_key_bundle.dart';
import 'package:lovesync_mobile/features/e2ee/domain/services/e2ee_crypto_service.dart';

class _FakeAuthStorage implements AuthStorage {
  _FakeAuthStorage(this.userId);

  final String? userId;

  @override
  Future<void> saveAccessToken(String value) async {}

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<void> deleteAccessToken() async {}

  @override
  Future<void> saveRefreshToken(String value) async {}

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<void> deleteRefreshToken() async {}

  @override
  Future<void> saveUserId(String value) async {}

  @override
  Future<String?> readUserId() async => userId;

  @override
  Future<void> deleteUserId() async {}
}

class _FakeE2eeLocalStorage extends E2eeLocalStorage {
  _FakeE2eeLocalStorage(this._keys);

  final Map<String, String> _keys;

  @override
  Future<String?> readPrivateKeyJson(String userId) async => _keys[userId];
}

void main() {
  group('decryptE2eeNotificationBody', () {
    test('decrypts real E2EE message payload locally using stored private key', () async {
      final crypto = E2eeCryptoService();
      final senderGen = crypto.generateAndProtectKeys(
        recoveryCode: '123456',
        iterations: 1000,
      );
      final recipientGen = crypto.generateAndProtectKeys(
        recoveryCode: '654321',
        iterations: 1000,
      );

      final encrypted = crypto.encryptMessage(
        plaintext: 'Em đang ở quán cà phê rồi nè!',
        senderKeys: LocalE2eeKeys(
          publicKey: senderGen.publicKey,
          privateKeyJson: senderGen.privateKeyJson,
          keyVersion: 1,
        ),
        partnerKeys: E2eeKeyBundle(
          userId: 'recipient-1',
          publicKey: recipientGen.publicKey,
          keyVersion: 1,
        ),
      );

      final result = await decryptE2eeNotificationBody(
        data: {
          'type': 'e2ee_chat_message',
          'senderName': 'Minh Anh',
          'fallbackBody': 'Minh Anh vừa gửi tin nhắn cho bạn',
          'encryptionJson': jsonEncode(encrypted.toJson()),
        },
        authStorage: _FakeAuthStorage('recipient-1'),
        e2eeLocalStorage: _FakeE2eeLocalStorage({
          'recipient-1': recipientGen.privateKeyJson,
        }),
        cryptoService: crypto,
      );

      expect(result, 'Em đang ở quán cà phê rồi nè!');
    });

    test('falls back cleanly when private key is missing', () async {
      final result = await decryptE2eeNotificationBody(
        data: {
          'type': 'e2ee_chat_message',
          'fallbackBody': 'Minh Anh vừa gửi tin nhắn cho bạn',
          'encryptionJson': '{"version":1}',
        },
        authStorage: _FakeAuthStorage('recipient-1'),
        e2eeLocalStorage: _FakeE2eeLocalStorage(const {}),
      );

      expect(result, 'Minh Anh vừa gửi tin nhắn cho bạn');
    });
  });
}
