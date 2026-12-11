import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const String messageChannelId = 'lovesync_messages';
  static const String messageChannelName = 'Tin nhắn LoveSync';
  static const String messageChannelDesc =
      'Thông báo tin nhắn mới đã được giải mã an toàn trên thiết bị';

  static Future<void> initialize() async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    const channel = AndroidNotificationChannel(
      messageChannelId,
      messageChannelName,
      description: messageChannelDesc,
      importance: Importance.max,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    _initialized = true;
  }

  static Future<void> showMessageNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    await initialize();

    final notificationId = DateTime.now().millisecondsSinceEpoch.remainder(
      100000,
    );
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        messageChannelId,
        messageChannelName,
        channelDescription: messageChannelDesc,
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _plugin.show(notificationId, title, body, details, payload: payload);
  }
}
