import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import '../repositories/fall_event_repository.dart';
import '../services/notification_storage_service.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationStorageService _storage;

  List<AppNotification> _notifications = [];

  NotificationProvider(this._storage) {
    _notifications = _storage.load();
  }

  List<AppNotification> get notifications => _notifications;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  void reload() {
    _notifications = _storage.load();
    notifyListeners();
  }

  Future<void> add(AppNotification notification) async {
    await _storage.save(notification);
    _notifications = _storage.load();
    notifyListeners();
  }

  Future<void> markRead(String id) async {
    await _storage.markRead(id);
    _notifications = _storage.load();
    notifyListeners();
  }

  Future<void> markAllRead() async {
    await _storage.markAllRead();
    _notifications = _storage.load();
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await _storage.delete(id);
    _notifications = _storage.load();
    notifyListeners();
  }

  Future<void> clearAll() async {
    await _storage.clearAll();
    _notifications = [];
    notifyListeners();
  }

  /// Fetch fall events từ backend và merge vào danh sách thông báo,
  /// tránh trùng lặp theo ID (fall_{event.id}) và theo thời gian gần (±30s).
  Future<void> syncFromApi(FallEventRepository repo) async {
    try {
      final falls = await repo.getFalls();
      final existingIds = _notifications.map((n) => n.id).toSet();

      final toAdd = <AppNotification>[];
      for (final fall in falls) {
        final id = 'fall_${fall.id}';
        if (!existingIds.contains(id) &&
            !_hasNearbyFallAlert(fall.timestamp)) {
          toAdd.add(AppNotification(
            id: id,
            type: 'fall_alert',
            title: 'Phát hiện té ngã',
            body: 'Camera ${fall.cameraId}',
            receivedAt: fall.timestamp,
          ));
        }
      }

      if (toAdd.isEmpty) return;

      final merged = [..._notifications, ...toAdd];
      merged.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
      await _storage.saveAll(merged);
      _notifications = _storage.load();
      notifyListeners();
    } catch (_) {}
  }

  /// Fetch pose records từ backend và merge vào danh sách thông báo.
  Future<void> syncPoseFromApi(FallEventRepository repo) async {
    try {
      final records = await repo.getPatientPoses(pageSize: 30);
      final existingIds = _notifications.map((n) => n.id).toSet();

      final toAdd = <AppNotification>[];
      for (final r in records) {
        final id = 'pose_${r.id}';
        if (!existingIds.contains(id)) {
          toAdd.add(AppNotification(
            id: id,
            type: 'pose_alert',
            title: 'Thay đổi tư thế',
            body: r.prevState != null
                ? '${r.personName}: ${poseStateLabel(r.prevState!)} → ${poseStateLabel(r.state)}'
                : '${r.personName}: ${poseStateLabel(r.state)}',
            receivedAt: r.timestamp,
          ));
        }
      }

      if (toAdd.isEmpty) return;

      final merged = [..._notifications, ...toAdd];
      merged.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
      await _storage.saveAll(merged);
      _notifications = _storage.load();
      notifyListeners();
    } catch (_) {}
  }

  bool _hasNearbyFallAlert(DateTime timestamp) {
    return _notifications.any((n) =>
        n.type == 'fall_alert' &&
        n.receivedAt.difference(timestamp).abs() <
            const Duration(seconds: 30));
  }
}

String poseStateLabel(String state) => switch (state.toUpperCase()) {
      'LYING' => 'Nằm',
      'SITTING' => 'Ngồi',
      'STANDING' => 'Đứng',
      'WALKING' => 'Đi bộ',
      'FALLING' => 'Đang ngã',
      _ => state,
    };
