# Kiến trúc & Thành phần Dự án — Fall Detection Frontend

## Tổng quan

Ứng dụng Flutter mobile theo dõi và cảnh báo té ngã thời gian thực.
Backend giao tiếp qua REST API (HTTP) và WebSocket; push notification qua Firebase Cloud Messaging (FCM).

```
Backend (FastAPI)
    ├── REST API   http://192.168.1.7:8000
    └── WebSocket  ws://192.168.1.7:8000/ws/live
          │
          ▼
Flutter App
    Services → Repositories → Providers → Screens/Widgets
```

---

## Công nghệ & Thư viện chính

| Thư viện | Phiên bản | Mục đích |
|---|---|---|
| `provider` | ^6.1.2 | State management |
| `go_router` | ^14.6.1 | Navigation / routing |
| `dio` | ^5.4.3 | HTTP client |
| `web_socket_channel` | ^3.0.1 | WebSocket |
| `firebase_core/auth/messaging` | ^3/^5/^15 | Auth + FCM push |
| `flutter_local_notifications` | ^18.0.1 | Local OS notifications |
| `shared_preferences` | ^2.3.0 | Persistent local storage |
| `flutter_dotenv` | ^5.2.1 | Biến môi trường `.env` |
| `cloudinary` (custom) | — | Upload ảnh khuôn mặt |
| `video_player` + `chewie` | ^2.8/^1.7 | Phát clip sự kiện |
| `cached_network_image` | ^3.4.1 | Cache ảnh mạng |

---

## Cấu trúc thư mục

```
lib/
├── main.dart                  # Khởi động app, khởi tạo DI toàn bộ
├── app.dart                   # MaterialApp.router, lifecycle observer
├── firebase_options.dart      # Config Firebase tự động sinh
│
├── core/
│   ├── constants.dart         # baseUrl, wsUrl, imageUrl()
│   ├── router.dart            # GoRouter — tất cả route + bottom nav shell
│   └── exceptions.dart        # ApiException
│
├── models/                    # Plain Dart data classes (immutable)
├── services/                  # I/O thực sự (network, WS, FCM, storage)
├── repositories/              # Lớp business logic gọi services
├── providers/                 # ChangeNotifier — state cho UI
└── screens/                   # UI — màn hình & widget
```

---

## Luồng khởi động (`main.dart`)

```
main()
  ├── dotenv.load('.env')
  ├── Firebase.initializeApp()
  ├── SharedPreferences.getInstance()
  ├── Dio + Auth interceptor (tự gắn Bearer token mỗi request)
  ├── Khởi tạo tất cả Services
  ├── Khởi tạo tất cả Repositories
  ├── Khởi tạo tất cả Providers
  ├── liveProvider.initialize()   ← kết nối WebSocket
  ├── appSettingsRepo.registerDevice(fcmToken)
  └── runApp(MultiProvider → App)
```

---

## Các lớp chi tiết

### 1. Models (`lib/models/`)

| File | Class | Mô tả |
|---|---|---|
| `auth_user.dart` | `AuthUser` | Người dùng đăng nhập: id, email, role, avatarUrl, token |
| `fall_event.dart` | `FallEvent` | Sự kiện té ngã: id, cameraId, timestamp, severity, snapshotUrl, clipUrl, velocity |
| `pose_event.dart` | `PoseEvent` | Sự kiện WS: type, cameraId, state, personId, personName, snapshotUrl |
| `pose_state.dart` | `PoseState` | Trạng thái camera hiện tại: cameraId, state, lastUpdate, snapshotUrl |
| `patient_pose_record.dart` | `PatientPoseRecord` | Bản ghi tư thế từ API: id, personId, personName, state, prevState |
| `app_notification.dart` | `AppNotification` | Thông báo nội bộ: id, type, title, body, receivedAt, isRead |
| `family_member.dart` | `FamilyMember` | Người thân được theo dõi: id, name, faceEnrollStatus |
| `emergency_contact.dart` | `EmergencyContact` | Số điện thoại nhận thông báo khẩn cấp |
| `face_log.dart` | `FaceLog` | Log nhận diện khuôn mặt: personId, timestamp, snapshotUrl |
| `report.dart` | `Report` | Báo cáo / phản hồi gửi admin |
| `threshold_config.dart` | `ThresholdConfig` | Ngưỡng phát hiện: velocity, confidence, lieDownSeconds |
| `feature_config.dart` | `FeatureConfig` | Bật/tắt tính năng: faceRecognition, soundDetection, sleepAsFall |

---

### 2. Services (`lib/services/`)

#### `ApiService`
Wrapper quanh Dio. Cung cấp `get / post / put / patch / delete`.
Map `DioException` → `ApiException` với message từ `detail` hoặc `message` của response.

#### `AuthService`
Dùng `firebase_auth` để đăng ký, đăng nhập, quên mật khẩu, lấy `idToken` hiện tại.

#### `WebSocketService`
Kết nối `ws://192.168.1.7:8000/ws/live`.
- Tự reconnect sau 5 giây khi mất kết nối.
- Gửi ping mỗi 25 giây; reconnect nếu không có message trong 60 giây.
- Parse JSON → `PoseEvent`, phát ra qua broadcast stream `events`.
- Phát trạng thái kết nối qua stream `connectionState`.

#### `NotificationService`
- Đăng ký FCM, tạo 2 notification channel: `fall_alerts` (max priority) và `general_notifications`.
- Foreground message → gọi callback `onNotification` + hiển thị local notification.
- Background/terminated → `_firebaseBackgroundHandler` (isolate riêng): lưu vào `SharedPreferences` + hiển thị OS notification.
- Hỗ trợ 4 loại FCM: `fall_alert`, `report_reply`, `admin_notification`, `pose_update`.

#### `NotificationStorageService`
Lưu/đọc danh sách `AppNotification` từ `SharedPreferences`.
- `load()` — đọc từ prefs.
- `save(notif)` — thêm vào đầu danh sách, giới hạn 100 item.
- `saveAll(list)` — ghi đè toàn bộ (dùng khi sync từ API).
- `saveFromBackground(notif)` — static, gọi từ background isolate.

#### `CloudinaryService`
Upload ảnh khuôn mặt lên Cloudinary dùng signed upload (HMAC-SHA1).

---

### 3. Repositories (`lib/repositories/`)

| Repository | Endpoint chính |
|---|---|
| `AuthRepository` | Firebase Auth + `/auth/profile`, `/auth/update-profile` |
| `FallEventRepository` | `GET /events/falls`, `GET /events/falls/:id`, `GET /events/live`, `GET /events/patient-poses` |
| `FamilyMemberRepository` | `GET/POST/DELETE /family/members` |
| `FaceLogRepository` | `GET /face-logs`, enroll face via Cloudinary + `/face/enroll` |
| `ContactRepository` | `GET/POST/DELETE /contacts` (emergency contacts) |
| `ReportRepository` | `GET/POST /reports` |
| `ThresholdRepository` | `GET/PUT /config/thresholds` |
| `FeatureRepository` | `GET/PUT /config/features` |
| `AppSettingsRepository` | `POST /devices/register` (FCM token) |

---

### 4. Providers (`lib/providers/`)

Tất cả đều là `ChangeNotifier`, được inject qua `MultiProvider` ở `main.dart`.

| Provider | State chính | Vai trò |
|---|---|---|
| `AuthProvider` | `user: AuthUser?`, `isAuthenticated` | Đăng nhập/đăng ký/đăng xuất, persist session |
| `LiveStatusProvider` | `cameraStates: List<PoseState>`, `isConnected` | Subscribe WS, phát `fallAlertStream` và `patientPoseStream` |
| `FallEventProvider` | `events: List<FallEvent>`, `isLoading`, `hasMore` | Phân trang danh sách té ngã từ API |
| `PatientPoseProvider` | `records: List<PatientPoseRecord>` | Lịch sử tư thế bệnh nhân từ API + WS |
| `NotificationProvider` | `notifications: List<AppNotification>`, `unreadCount` | Lưu thông báo, `syncFromApi()` chống duplicate |
| `FamilyMemberProvider` | `members: List<FamilyMember>` | CRUD người thân |
| `ContactProvider` | `contacts: List<EmergencyContact>` | CRUD số điện thoại nhận cảnh báo |
| `FaceLogProvider` | `logs: List<FaceLog>` | Xem log nhận diện khuôn mặt |
| `ReportProvider` | `reports: List<Report>` | Gửi & xem báo cáo |
| `ThresholdProvider` | `config: ThresholdConfig?` | Đọc/ghi ngưỡng phát hiện |
| `FeatureProvider` | `config: FeatureConfig?` | Đọc/ghi bật/tắt tính năng AI |

---

### 5. Screens & Routes (`lib/screens/`)

#### Navigation shell (`go_router` + bottom nav 3 tab)

```
/                 → NotificationsScreen   (tab 0)
/history          → HistoryScreen         (tab 1)
/settings         → SettingsScreen        (tab 2)
  /settings/profile       → ProfileScreen
  /settings/family        → FamilyListScreen
    /settings/family/register   → FamilyRegisterScreen
    /settings/family/face-logs  → FaceLogScreen
  /settings/contacts      → ContactsScreen
  /settings/reports       → ReportsScreen
```

#### Auth routes (không có bottom nav)

```
/login            → LoginScreen
/register         → RegisterScreen
/forgot-password  → ForgotPasswordScreen
```

#### Modal route

```
/alert            → FallAlertScreen  (nhận PoseEvent qua extra)
```

---

#### Mô tả từng màn hình

| Màn hình | File | Chức năng |
|---|---|---|
| `LoginScreen` | `auth/login_screen.dart` | Đăng nhập Firebase email/password |
| `RegisterScreen` | `auth/register_screen.dart` | Đăng ký tài khoản mới |
| `ForgotPasswordScreen` | `auth/forgot_password_screen.dart` | Gửi email đặt lại mật khẩu |
| `NotificationsScreen` | `notifications/notifications_screen.dart` | Danh sách thông báo (fall_alert, pose_alert), pull-to-refresh sync API |
| `HistoryScreen` | `history/history_screen.dart` | Lịch sử té ngã + tư thế bệnh nhân, filter theo ngày |
| `SettingsScreen` | `settings/settings_screen.dart` | Hub cài đặt: profile, gia đình, contacts, báo cáo, config AI |
| `ProfileScreen` | `settings/profile_screen.dart` | Xem/sửa thông tin tài khoản, đổi avatar |
| `FamilyListScreen` | `family/family_list_screen.dart` | Danh sách người thân đã đăng ký |
| `FamilyRegisterScreen` | `family/family_register_screen.dart` | Đăng ký người thân + upload ảnh khuôn mặt lên Cloudinary |
| `FaceLogScreen` | `family/face_log_screen.dart` | Log nhận diện khuôn mặt, xem ảnh snapshot |
| `ContactsScreen` | `contacts/contacts_screen.dart` | Quản lý số điện thoại nhận cảnh báo (tối đa 5) |
| `ReportsScreen` | `reports/reports_screen.dart` | Gửi báo cáo lỗi / đề xuất tính năng |
| `FallAlertScreen` | `alert/fall_alert_screen.dart` | Modal full-screen khi phát hiện té ngã qua WS |
| `DashboardScreen` | `dashboard/dashboard_screen.dart` | Xem live camera states dạng grid (không trong bottom nav) |

---

## Luồng dữ liệu real-time

```
Backend WS
    │ PoseEvent JSON
    ▼
WebSocketService.events (broadcast stream)
    │
    ▼
LiveStatusProvider._handleWsEvent()
    ├─ type: "fall_alert"   → fallAlertStream
    │       ▼
    │   app.dart: router.push('/alert')  +  NotificationProvider.add()
    │
    ├─ type: "state_update" / "pose_update"
    │       → cameraStates map → notifyListeners()
    │
    └─ type: "patient_pose" → patientPoseStream
            ▼
        PatientPoseProvider.addFromWs()  +  NotificationProvider.add()
```

---

## Luồng thông báo (FCM + WS)

```
                    ┌─────────────────────────────────┐
                    │         Backend                  │
                    └──────┬───────────────┬───────────┘
                    FCM push               WS event
                           │               │
              ┌────────────┘               └─────────────┐
              │ App terminated/background  │ App foreground
              ▼                            ▼
  _firebaseBackgroundHandler          LiveStatusProvider
  - Hiển thị OS notification          - fallAlertStream
  - Lưu SharedPreferences             - NotificationProvider.add()
    ID: fall_{event_id}
              │
              └─ User mở app
                     ▼
                app.dart: syncFromApi()
                - GET /events/falls
                - Dedup 2 lớp (ID + timestamp ±30s)
                - Merge vào danh sách
```

Xem chi tiết: [fix_notification.md](fix_notification.md)

---

## Xác thực (Authentication)

- Firebase Authentication (email/password).
- `AuthService.getIdToken()` lấy Firebase ID token tươi.
- Dio interceptor tự động gắn `Authorization: Bearer <token>` vào mọi request.
- `AuthProvider` persist session qua `SharedPreferences`; tự restore khi app khởi động lại.
- `GoRouter.redirect` bảo vệ route: chưa đăng nhập → `/login`; đã đăng nhập → không cho vào `/login`.

---

## Cấu hình môi trường

File `.env` (không commit):

```
CLOUDINARY_CLOUD_NAME=...
CLOUDINARY_API_KEY=...
CLOUDINARY_API_SECRET=...
```

Địa chỉ backend hardcode trong `lib/core/constants.dart`:

```dart
static const String baseUrl = 'http://192.168.1.7:8000';
static const String wsUrl  = 'ws://192.168.1.7:8000/ws/live';
```

---

## Sơ đồ phụ thuộc tóm tắt

```
main.dart
  └─ MultiProvider
       ├─ AuthProvider          ← AuthRepository ← AuthService (Firebase)
       ├─ LiveStatusProvider    ← WebSocketService + FallEventRepository
       ├─ FallEventProvider     ← FallEventRepository ← ApiService (Dio)
       ├─ PatientPoseProvider   ← FallEventRepository
       ├─ NotificationProvider  ← NotificationStorageService (SharedPreferences)
       ├─ FamilyMemberProvider  ← FamilyMemberRepository ← ApiService
       ├─ ContactProvider       ← ContactRepository ← Dio
       ├─ FaceLogProvider       ← FaceLogRepository ← ApiService
       ├─ ReportProvider        ← ReportRepository ← Dio
       ├─ ThresholdProvider     ← ThresholdRepository ← ApiService
       ├─ FeatureProvider       ← FeatureRepository ← ApiService
       ├─ NotificationService   (FCM, LocalNotifications)
       ├─ CloudinaryService     (upload ảnh)
       └─ FallEventRepository   (expose trực tiếp cho syncFromApi)
```
