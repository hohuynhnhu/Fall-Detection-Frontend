import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  // Background FCM messages are handled by the OS notification tray.
}

class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  static const _channelId = 'fall_alerts';
  static const _channelName = 'Fall Alerts';

  Future<void> initialize() async {
    FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await _initLocalNotifications();

    _fcmToken = await _messaging.getToken();

    _messaging.onTokenRefresh.listen((token) {
      _fcmToken = token;
    });

    FirebaseMessaging.onMessage.listen(_handleForeground);
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);
    await _localNotifications.initialize(settings);

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      importance: Importance.max,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  void _handleForeground(RemoteMessage message) {
    showFallAlert(
      message.data['camera_id'] ?? 'Unknown',
      message.notification?.body ?? 'A fall was detected.',
    );
  }

  Future<void> showFallAlert(String cameraId, String detail) async {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
    );
    await _localNotifications.show(
      0,
      'Fall Detected!',
      'Camera $cameraId — $detail',
      const NotificationDetails(android: androidDetails),
    );
  }
}
