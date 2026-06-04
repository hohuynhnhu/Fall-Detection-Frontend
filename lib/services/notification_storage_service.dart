import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_notification.dart';

class NotificationStorageService {
  static const _key = 'app_notifications';
  static const _maxItems = 50;

  final SharedPreferences _prefs;
  NotificationStorageService(this._prefs);

  Future<void> save(AppNotification notification) async {
    final list = _parseList(_prefs.getStringList(_key) ?? []);
    list.insert(0, notification);
    if (list.length > _maxItems) list.removeRange(_maxItems, list.length);
    await _flush(list);
  }

  List<AppNotification> load() {
    return _parseList(_prefs.getStringList(_key) ?? []);
  }

  Future<void> markRead(String id) async {
    final list = _parseList(_prefs.getStringList(_key) ?? []);
    final idx = list.indexWhere((n) => n.id == id);
    if (idx == -1) return;
    list[idx] = list[idx].copyWith(isRead: true);
    await _flush(list);
  }

  Future<void> markAllRead() async {
    final list =
        _parseList(_prefs.getStringList(_key) ?? [])
            .map((n) => n.copyWith(isRead: true))
            .toList();
    await _flush(list);
  }

  Future<void> delete(String id) async {
    final list = _parseList(_prefs.getStringList(_key) ?? [])
      ..removeWhere((n) => n.id == id);
    await _flush(list);
  }

  Future<void> clearAll() async {
    await _prefs.remove(_key);
  }

  Future<void> saveAll(List<AppNotification> notifications) async {
    final capped = notifications.take(_maxItems).toList();
    await _flush(capped);
  }

  Future<void> _flush(List<AppNotification> list) async {
    await _prefs.setStringList(
      _key,
      list.map((n) => jsonEncode(n.toJson())).toList(),
    );
  }

  static List<AppNotification> _parseList(List<String> raw) {
    return raw
        .map((s) {
          try {
            return AppNotification.fromJson(
                jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<AppNotification>()
        .toList();
  }

  /// Dùng trong background isolate (FCM background handler).
  static Future<void> saveFromBackground(AppNotification notification) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    final list = _parseList(raw);
    list.insert(0, notification);
    if (list.length > _maxItems) list.removeRange(_maxItems, list.length);
    await prefs.setStringList(
      _key,
      list.map((n) => jsonEncode(n.toJson())).toList(),
    );
  }
}
