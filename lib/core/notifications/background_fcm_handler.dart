import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_callkit_incoming/entities/android_params.dart';
import 'package:flutter_callkit_incoming/entities/call_kit_params.dart';
import 'package:flutter_callkit_incoming/entities/ios_params.dart';
import 'package:flutter_callkit_incoming/entities/notification_params.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:lovesync_mobile/core/constants/api_constants.dart';
import 'package:lovesync_mobile/core/notifications/local_notification_service.dart';
import 'package:lovesync_mobile/core/storage/auth_storage.dart';
import 'package:lovesync_mobile/core/storage/impl/secure_auth_storage.dart';
import 'package:lovesync_mobile/features/e2ee/data/datasources/e2ee_local_storage.dart';
import 'package:lovesync_mobile/features/e2ee/domain/entities/e2ee_message_encryption.dart';
import 'package:lovesync_mobile/features/e2ee/domain/services/e2ee_crypto_service.dart';
import 'package:lovesync_mobile/firebase_options.dart';

/// Decrypts an incoming E2EE chat FCM `data` payload locally on-device using
/// the user's private key stored in FlutterSecureStorage.
/// Never throws — falls back to [fallbackBody] if key or payload is unavailable.
Future<String> decryptE2eeNotificationBody({
  required Map<String, dynamic> data,
  AuthStorage? authStorage,
  E2eeLocalStorage? e2eeLocalStorage,
  E2eeCryptoService? cryptoService,
}) async {
  final fallback =
      data['fallbackBody']?.toString().trim().isNotEmpty == true
          ? data['fallbackBody'].toString().trim()
          : 'Bạn có tin nhắn mới';

  final rawEncryption = data['encryptionJson']?.toString().trim() ?? '';
  if (rawEncryption.isEmpty) {
    return fallback;
  }

  try {
    final storage = authStorage ?? SecureAuthStorage();
    final userId = await storage.readUserId();
    if (userId == null || userId.isEmpty) {
      return fallback;
    }

    final e2eeStorage = e2eeLocalStorage ?? E2eeLocalStorage();
    final privateKeyJson = await e2eeStorage.readPrivateKeyJson(userId);
    if (privateKeyJson == null || privateKeyJson.isEmpty) {
      return fallback;
    }

    final decoded = jsonDecode(rawEncryption);
    if (decoded is! Map<String, dynamic>) {
      return fallback;
    }

    final encryption = E2eeMessageEncryption.fromJson(decoded);
    final crypto = cryptoService ?? E2eeCryptoService();
    final plaintext = crypto.decryptMessage(
      encryption: encryption,
      privateKeyJson: privateKeyJson,
      isMine: false,
    );

    final trimmed = plaintext.trim();
    return trimmed.isNotEmpty ? trimmed : fallback;
  } catch (error) {
    debugPrint('Local E2EE notification decrypt fallback: $error');
    return fallback;
  }
}

Future<void> showNativeIncomingCallFromData(Map<String, dynamic> data) async {
  final callId = data['callId']?.toString().trim() ?? '';
  if (callId.isEmpty) return;

  final callerName =
      data['callerName']?.toString().trim().isNotEmpty == true
          ? data['callerName'].toString().trim()
          : 'Người ấy';
  final rawAvatar = data['callerAvatar']?.toString().trim() ?? '';
  final avatar =
      rawAvatar.isNotEmpty ? ApiConstants.resolveMediaUrl(rawAvatar) : '';
  final isVideo = data['callType']?.toString().toLowerCase() == 'video';

  final params = CallKitParams(
    id: callId,
    nameCaller: callerName,
    appName: 'LoveSync',
    avatar: avatar.isNotEmpty ? avatar : null,
    handle: isVideo ? 'Cuộc gọi video LoveSync' : 'Cuộc gọi thoại LoveSync',
    type: isVideo ? 1 : 0,
    duration: 45000,
    textAccept: 'Nghe',
    textDecline: 'Từ chối',
    missedCallNotification: const NotificationParams(
      showNotification: true,
      isShowCallback: false,
      subtitle: 'Cuộc gọi nhỡ',
    ),
    extra: <String, dynamic>{
      'callId': callId,
      'callType': isVideo ? 'video' : 'audio',
      'callerId': data['callerId']?.toString() ?? '',
      'callerName': callerName,
      'callerAvatar': avatar,
    },
    android: const AndroidParams(
      isCustomNotification: true,
      isShowLogo: false,
      ringtonePath: 'system_ringtone_default',
      backgroundColor: '#170F16',
      actionColor: '#E93572',
      textColor: '#FDF3F7',
      incomingCallNotificationChannelName: 'Cuộc gọi đến LoveSync',
      missedCallNotificationChannelName: 'Cuộc gọi nhỡ LoveSync',
      isShowFullLockedScreen: true,
    ),
    ios: const IOSParams(
      iconName: 'AppIcon',
      handleType: 'generic',
      supportsVideo: true,
      maximumCallGroups: 1,
      maximumCallsPerCallGroup: 1,
      audioSessionMode: 'default',
      audioSessionActive: true,
      supportsDTMF: false,
      supportsHolding: false,
      supportsGrouping: false,
      supportsUngrouping: false,
      ringtonePath: 'system_ringtone_default',
    ),
  );

  await FlutterCallkitIncoming.showCallkitIncoming(params);
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (_) {
    // Ignore duplicate default app initialization on Android
  }

  final data = message.data;
  final type = data['type']?.toString() ?? '';

  if (type == 'incoming_call') {
    await showNativeIncomingCallFromData(data);
    return;
  }

  if (type == 'call_cancelled' || type == 'call_ended') {
    final callId = data['callId']?.toString().trim() ?? '';
    if (callId.isNotEmpty) {
      await FlutterCallkitIncoming.endCall(callId);
    } else {
      await FlutterCallkitIncoming.endAllCalls();
    }
    return;
  }

  if (type == 'e2ee_chat_message') {
    final senderName =
        data['senderName']?.toString().trim().isNotEmpty == true
            ? data['senderName'].toString().trim()
            : 'LoveSync';
    final decryptedBody = await decryptE2eeNotificationBody(data: data);
    await LocalNotificationService.showMessageNotification(
      title: senderName,
      body: decryptedBody,
      payload: 'chat',
    );
  }
}
