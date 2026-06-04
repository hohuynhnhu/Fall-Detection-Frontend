# Fall Detection Frontend

Ứng dụng Flutter theo dõi và cảnh báo ngã người cao tuổi — đồ án tốt nghiệp.

---

## Tổng quan

Ứng dụng kết nối với hệ thống camera AI để phát hiện ngã theo thời gian thực. Khi phát hiện ngã, hệ thống gửi cảnh báo qua WebSocket và FCM push notification đến điện thoại người thân.

---

## Cấu hình backend

| Thông số | Giá trị |
|---|---|
| Base URL | `http://192.168.1.28:8000` |
| WebSocket | `ws://192.168.1.28:8000/ws/live` |
| Camera ID mặc định | `cam_0` |

> Đổi địa chỉ IP tại `lib/core/constants.dart`.

---

## Kiến trúc

```
services → repositories → providers (ChangeNotifier) → screens
```

- **HTTP**: Dio (shared instance, interceptor tự gắn `Authorization: Bearer <firebase_id_token>`)
- **WebSocket**: `WebSocketService` → `LiveStatusProvider` subscribe stream
- **Auth**: Firebase Auth (email/password) → backend trả `access_token`
- **Push**: FCM + `flutter_local_notifications` (background & foreground)

### Cấu trúc thư mục

```
lib/
├── core/
│   ├── constants.dart        # Base URL, WS URL
│   ├── router.dart           # go_router — toàn bộ route
│   └── exceptions.dart
├── models/                   # Plain Dart classes, fromJson
├── services/
│   ├── api_service.dart      # Dio wrapper cho hầu hết repositories
│   ├── auth_service.dart     # Firebase Auth wrapper
│   ├── websocket_service.dart
│   └── notification_service.dart
├── repositories/             # HTTP calls, map lỗi
├── providers/                # ChangeNotifier, state management
└── screens/
    ├── auth/                 # Login, Register
    ├── dashboard/            # Live status, recent falls
    ├── history/              # Lịch sử sự kiện ngã
    ├── settings/             # Cấu hình threshold, feature, camera
    ├── contacts/             # Số điện thoại nhận thông báo
    ├── reports/              # Phản hồi & hỗ trợ
    ├── alert/                # Màn hình cảnh báo ngã
    └── shared/               # Widget dùng chung
```

---

## API Endpoints

### Auth
| Method | Endpoint | Body |
|---|---|---|
| POST | `/auth/register` | `{ email, password, display_name }` |
| POST | `/auth/login` | `{ email, password }` |
| GET | `/auth/me` | — |
| POST | `/auth/change-password` | `{ new_password }` |

### Thiết bị (FCM)
| Method | Endpoint | Body |
|---|---|---|
| POST | `/devices/register` | `{ token, platform: "android" }` |
| DELETE | `/devices/unregister` | `{ token }` |

### Family Members
| Method | Endpoint | Body / Query |
|---|---|---|
| GET | `/family-members` | — |
| POST | `/family-members` | `{ name, relationship, is_patient, camera_id }` |
| PATCH | `/family-members/{id}` | `{ is_patient, camera_id, notify_on_fall }` |
| DELETE | `/family-members/{id}` | — |

### Emergency Contacts
| Method | Endpoint | Body |
|---|---|---|
| GET | `/api/contacts` | — |
| POST | `/api/contacts` | `{ name, phone, relation }` |
| PATCH | `/api/contacts/{id}` | `{ name, phone, relation, is_active }` |
| DELETE | `/api/contacts/{id}` | — |

### Fall Events
| Method | Endpoint | Query |
|---|---|---|
| GET | `/events/falls` | `camera_id, page, page_size` |
| GET | `/events/live` | `camera_id` |

### Reports (Phản hồi & Hỗ trợ)
| Method | Endpoint | Body / Query |
|---|---|---|
| POST | `/reports` | `{ category, title, description }` |
| GET | `/reports` | `status?, page, page_size` |
| GET | `/reports/{id}` | — |

**category:** `bug` \| `feature` \| `question` \| `other`  
**status:** `pending` → `in_progress` → `resolved` / `closed`

---

## WebSocket Events

Endpoint: `ws://192.168.1.28:8000/ws/live`

| Event | Mô tả |
|---|---|
| `fall_alert` | Phát hiện ngã → app điều hướng đến `/alert` |
| `state_update` | Trạng thái camera (online/offline) |
| `pose_update` | Cập nhật tư thế theo thời gian thực |

---

## FCM Push Notification

| `data.type` | Xử lý |
|---|---|
| `fall_alert` | Hiển thị local notification |
| `pose_update` | Bỏ qua (đã xử lý qua WS) |

---

## Chức năng chính

- **Live Dashboard**: Xem trạng thái camera, tư thế hiện tại, danh sách ngã gần đây
- **Fall History**: Lịch sử sự kiện ngã, filter theo thời gian, xem video clip
- **Fall Alert**: Màn hình cảnh báo full-screen khi phát hiện ngã
- **Emergency Contacts**: Quản lý tối đa 5 số điện thoại nhận thông báo
- **Family Members**: Quản lý thành viên gia đình, gán camera
- **Settings**: Cấu hình threshold phát hiện ngã, bật/tắt tính năng AI
- **Reports**: Gửi báo cáo lỗi / đề xuất, xem lịch sử và phản hồi từ admin

---

## Cài đặt & Chạy

### Yêu cầu

- Flutter SDK ≥ 3.10.7
- Android device / emulator (Android 6.0+)
- Backend server đang chạy tại địa chỉ đã cấu hình

### Dependencies chính

| Package | Mục đích |
|---|---|
| `dio` | HTTP client |
| `provider` | State management |
| `go_router` | Navigation |
| `firebase_auth` | Xác thực |
| `firebase_messaging` | Push notification |
| `flutter_local_notifications` | Hiển thị notification |
| `web_socket_channel` | WebSocket |
| `video_player` + `chewie` | Phát video clip |
| `cached_network_image` | Cache ảnh |
| `shared_preferences` | Local storage |

### Chạy ứng dụng

```bash
flutter pub get
flutter run
```

### Build APK

```bash
flutter build apk --release
```

---

## Lưu ý

- Ứng dụng yêu cầu thiết bị và backend cùng mạng LAN (Wi-Fi)
- Đổi `baseUrl` trong `lib/core/constants.dart` khi deploy sang server khác
- Firebase config nằm tại `lib/firebase_options.dart` (không commit key thật lên git public)
