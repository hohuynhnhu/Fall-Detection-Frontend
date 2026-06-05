//lib/services/notification_service.dart
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/app_notification.dart';
import '../services/notification_storage_service.dart';

const _fallChannelId = 'fall_alerts';
const _fallChannelName = 'Fall Alerts';
const _generalChannelId = 'general_notifications';
const _generalChannelName = 'Thông báo chung';

AppNotification _buildAppNotification(RemoteMessage message, String type) {
  if (type == 'fall_alert') {
    final eventId = message.data['event_id'];
    final id = eventId != null
        ? 'fall_$eventId'
        : 'fcm_${DateTime.now().millisecondsSinceEpoch}';
    return AppNotification(
      id: id,
      type: type,
      title: 'Phát hiện té ngã',
      body: 'Camera ${message.data['camera_id'] ?? 'Unknown'}',
      receivedAt: DateTime.now(),
    );
  } else if (type == 'report_reply') {
    final id = 'fcm_${DateTime.now().millisecondsSinceEpoch}';
    return AppNotification(
      id: id,
      type: type,
      title: 'Phản hồi báo cáo',
      body:
          '${message.data['report_title'] ?? 'Báo cáo'}: ${message.data['reply'] ?? ''}',
      receivedAt: DateTime.now(),
    );
  } else {
    final id = 'fcm_${DateTime.now().millisecondsSinceEpoch}';
    return AppNotification(
      id: id,
      type: type,
      title: message.data['title'] ?? 'Thông báo',
      body: message.data['body'] ?? '',
      receivedAt: DateTime.now(),
    );
  }
}

@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  final type = message.data['type'];
  // Bỏ qua pose_update (WS xử lý); bỏ qua các type không rõ
  if (type == null || type == 'pose_update') return;

  final plugin = FlutterLocalNotificationsPlugin();
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  await plugin
      .initialize(const InitializationSettings(android: androidSettings));

  final String title;
  final String body;
  final int notifId;
  final String channelId;
  final String channelName;
  final Importance importance;

  if (type == 'fall_alert') {
    title = 'Phát hiện té ngã!';
    body =
        'Camera ${message.data['camera_id'] ?? 'Unknown'} phát hiện người ngã';
    notifId = 0;
    channelId = _fallChannelId;
    channelName = _fallChannelName;
    importance = Importance.max;
  } else if (type == 'report_reply') {
    title = 'Phản hồi báo cáo';
    body =
        '${message.data['report_title'] ?? 'Báo cáo'}: ${message.data['reply'] ?? ''}';
    notifId = 1;
    channelId = _generalChannelId;
    channelName = _generalChannelName;
    importance = Importance.high;
  } else {
    // admin_notification và các type khác
    title = message.data['title'] ?? 'Thông báo';
    body = message.data['body'] ?? '';
    notifId = 2;
    channelId = _generalChannelId;
    channelName = _generalChannelName;
    importance = Importance.high;
  }

  // Lưu vào SharedPreferences để NotificationProvider load khi app mở
  await NotificationStorageService.saveFromBackground(
      _buildAppNotification(message, type));

  final androidDetails = AndroidNotificationDetails(
    channelId,
    channelName,
    importance: importance,
    priority: Priority.high,
    fullScreenIntent: type == 'fall_alert',
  );
  await plugin.show(
      notifId, title, body, NotificationDetails(android: androidDetails));
}

class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  /// Callback được gọi mỗi khi có notification mới ở foreground.
  /// main.dart set callback này để NotificationProvider lưu vào storage.
  void Function(AppNotification)? onNotification;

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
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);
    await _localNotifications.initialize(settings);

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _fallChannelId,
        _fallChannelName,
        importance: Importance.max,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _generalChannelId,
        _generalChannelName,
        importance: Importance.high,
      ),
    );
  }

  void _handleForeground(RemoteMessage message) {
    final type = message.data['type'];
    switch (type) {
      case 'fall_alert':
        final notif = _buildAppNotification(message, type);
        onNotification?.call(notif);
        // showFallAlert(
        //   message.data['camera_id'] ?? 'Unknown',
        //   message.notification?.body ?? 'A fall was detected.',
        // );
        break;

      case 'report_reply':
        final notif = _buildAppNotification(message, type);
        onNotification?.call(notif);
        _showGeneralNotification(
          id: 1,
          title: notif.title,
          body: notif.body,
        );
      case 'admin_notification':
        final notif = _buildAppNotification(message, type);
        onNotification?.call(notif);
        _showGeneralNotification(
          id: 2,
          title: notif.title,
          body: notif.body,
        );
      case 'pose_update':
        final name = message.data['name'] ?? 'Người dùng';
        final state = message.data['state'] ?? '';
        final stateVn = switch (state) {
          'STANDING' => 'đang đứng',
          'SITTING' => 'đang ngồi',
          'LYING' => 'đang nằm',
          'WALKING' => 'đang đi lại',
          _ => state,
        };
        _showGeneralNotification(
          id: 3,
          title: 'Cập nhật tư thế',
          body: '$name $stateVn',
        );
    }
  }

  Future<void> showFallAlert(String cameraId, String detail) async {
    const androidDetails = AndroidNotificationDetails(
      _fallChannelId,
      _fallChannelName,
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

  Future<void> _showGeneralNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      _generalChannelId,
      _generalChannelName,
      importance: Importance.high,
      priority: Priority.high,
    );
    await _localNotifications.show(
      id,
      title,
      body,
      const NotificationDetails(android: androidDetails),
    );
  }
}
