# Fix: Thông báo té ngã khi app đóng / mở lại

## Vấn đề

Khi app bị tắt hoàn toàn (terminated) và có sự kiện té ngã xảy ra:

1. **FCM background handler** chạy trong isolate riêng, hiển thị notification hệ thống và lưu vào `SharedPreferences` bằng ID `fcm_<timestamp>`.
2. Khi app mở lại, `NotificationProvider` load từ `SharedPreferences` — về lý thuyết là đúng, nhưng thiếu cơ chế **fallback từ DB** nếu FCM không được deliver (mạng yếu, thiết bị ngủ, v.v.).
3. Nếu app đang chạy → WS fall_alert → lưu với ID `ws_<timestamp>`. Khi sync từ API sau đó, sinh ra bản sao (duplicate) cho cùng một sự kiện vì ID khác nhau.

## Giải pháp

Khi app mở lại hoặc resume từ background, **luôn fetch `/events/falls` từ backend** và merge vào danh sách thông báo, đảm bảo không bỏ sót bất kỳ sự kiện nào dù FCM có thất bại.

---

## Các file đã thay đổi

### 1. `lib/services/notification_service.dart`

**Mục đích:** Khi FCM deliver `fall_alert`, dùng `fall_{event_id}` làm ID notification thay vì `fcm_<timestamp>` — để sau này khi API sync chạy, hai bản ghi có cùng ID và không bị duplicate.

```dart
// Trước
final id = 'fcm_${DateTime.now().millisecondsSinceEpoch}';

// Sau
final eventId = message.data['event_id'];
final id = eventId != null
    ? 'fall_$eventId'
    : 'fcm_${DateTime.now().millisecondsSinceEpoch}';
```

> Nếu backend chưa gửi `event_id` trong FCM payload thì fallback về timestamp như cũ. Khi backend bổ sung `event_id`, dedup sẽ hoạt động hoàn hảo.

---

### 2. `lib/services/notification_storage_service.dart`

**Thêm method `saveAll`** để ghi đè toàn bộ danh sách (dùng khi merge từ API):

```dart
Future<void> saveAll(List<AppNotification> notifications) async {
  final capped = notifications.take(_maxItems).toList();
  await _flush(capped);
}
```

---

### 3. `lib/providers/notification_provider.dart`

**Thêm method `syncFromApi`** — fetch fall events từ backend, merge vào danh sách hiện tại, chống duplicate 2 lớp:

```dart
Future<void> syncFromApi(FallEventRepository repo) async {
  try {
    final falls = await repo.getFalls();
    final existingIds = _notifications.map((n) => n.id).toSet();

    final toAdd = <AppNotification>[];
    for (final fall in falls) {
      final id = 'fall_${fall.id}';
      if (!existingIds.contains(id) && !_hasNearbyFallAlert(fall.timestamp)) {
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
```

**Chống duplicate 2 lớp:**

| Lớp | Cơ chế |
|-----|--------|
| Lớp 1 — ID | Kiểm tra `fall_{event.id}` đã có trong storage chưa |
| Lớp 2 — Timestamp | Kiểm tra đã có `fall_alert` nào trong ±30 giây cùng thời điểm chưa (loại bỏ `ws_<ts>` / `fcm_<ts>` trùng sự kiện) |

---

### 4. `lib/main.dart`

**Expose `FallEventRepository` vào Provider tree** để `app.dart` và các screen có thể truy cập:

```dart
Provider.value(value: fallEventRepo),
```

---

### 5. `lib/app.dart`

**Thêm `WidgetsBindingObserver`** để lắng nghe lifecycle và sync khi cần:

```dart
class _AppState extends State<App> with WidgetsBindingObserver {
```

**3 thời điểm trigger `syncFromApi`:**

| Trigger | Mô tả |
|---------|-------|
| App khởi động (đã auth) | `addPostFrameCallback` → `syncFromApi` ngay sau frame đầu |
| Auth state → authenticated | `authProvider.addListener(_onAuthChanged)` |
| App resume từ background | `didChangeAppLifecycleState(resumed)` |

---

### 6. `lib/screens/notifications/notifications_screen.dart`

**`initState`** thay `reload()` bằng `syncFromApi` để luôn fetch từ network khi mở màn hình:

```dart
WidgetsBinding.instance.addPostFrameCallback((_) {
  final repo = context.read<FallEventRepository>();
  context.read<NotificationProvider>().syncFromApi(repo);
});
```

**Pull-to-refresh** cũng gọi `syncFromApi`:

```dart
onRefresh: () => provider.syncFromApi(context.read<FallEventRepository>()),
```

---

## Luồng hoạt động sau khi fix

```
App đóng → Té ngã xảy ra
    │
    ├─ Backend gửi FCM push notification
    │       └─ _firebaseBackgroundHandler chạy
    │               ├─ Hiển thị OS notification
    │               └─ Lưu vào SharedPreferences
    │                   ID: fall_{event_id} nếu có, else fcm_{ts}
    │
    └─ User mở app
            │
            ├─ NotificationProvider constructor
            │   └─ Load từ SharedPreferences (có FCM notification)
            │
            └─ app.dart: syncFromApi() chạy
                    ├─ GET /events/falls?camera_id=cam_0&page=1&page_size=20
                    ├─ Tạo notification với ID fall_{event.id}
                    ├─ Dedup: ID match hoặc timestamp ±30s → bỏ qua
                    └─ Merge, sort theo timestamp giảm dần, lưu storage
                            └─ NotificationsScreen hiển thị đầy đủ
```

---

## API endpoint sử dụng

```
GET /events/falls?camera_id=cam_0&page=1&page_size=20
```

Response:
```json
{
  "ok": true,
  "items": [
    {
      "id": "abc123",
      "camera_id": "cam_0",
      "timestamp": "2026-05-28T03:00:00Z",
      "severity": "high",
      "datetime_vn": "28/05/2026 10:00:00"
    }
  ]
}
```

---

## Lưu ý cho backend

Để dedup hoạt động tốt nhất, backend nên gửi thêm `event_id` trong FCM data payload:

```json
{
  "data": {
    "type": "fall_alert",
    "camera_id": "cam_0",
    "event_id": "abc123"
  }
}
```

Khi đó FCM notification và API-synced notification sẽ có cùng ID `fall_abc123` → không bao giờ duplicate.
