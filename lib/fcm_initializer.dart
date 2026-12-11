import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:lovesync_mobile/core/storage/auth_storage.dart';
import 'package:lovesync_mobile/core/storage/impl/secure_auth_storage.dart';

class FcmInitializer {
  static final StreamController<void> _notificationController =
      StreamController<void>.broadcast();
  static Stream<void> get onNotification => _notificationController.stream;

  static bool _appConfigured = false;
  static String? _lastRegisteredUserId;
  static StreamSubscription<RemoteMessage>? _foregroundSubscription;

  static Future<void> init({
    String? userId,
    AuthStorage? authStorage,
  }) async {
    if (Firebase.apps.isEmpty) {
      return;
    }

    final storage = authStorage ?? SecureAuthStorage();
    final resolvedUserId =
        (userId != null && userId.isNotEmpty) ? userId : await storage.readUserId();

    if (!_appConfigured) {
      await _configureAppLevel();
    }

    if (resolvedUserId == null || resolvedUserId.isEmpty) {
      return;
    }

    if (_lastRegisteredUserId == resolvedUserId) {
      return;
    }

    _lastRegisteredUserId = resolvedUserId;
  }

  static Future<void> _configureAppLevel() async {
    if (Firebase.apps.isEmpty) return;
    try {
      await _foregroundSubscription?.cancel();
      _foregroundSubscription = FirebaseMessaging.onMessage.listen((message) {
        debugPrint(
          'FCM foreground: ${message.notification?.title ?? message.data['type'] ?? 'notification'}',
        );
        if (!_notificationController.isClosed) {
          _notificationController.add(null);
        }
      });
      _appConfigured = true;
    } catch (error) {
      debugPrint('Không thể khởi tạo listener FCM foreground: $error');
    }
  }

  static void clearUser() {
    _lastRegisteredUserId = null;
  }

  static void dispose() {
    unawaited(_foregroundSubscription?.cancel());
    _foregroundSubscription = null;
    _appConfigured = false;
    _lastRegisteredUserId = null;
  }
}
