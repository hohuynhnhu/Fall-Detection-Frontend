import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../core/exceptions.dart';
import '../models/auth_user.dart';
import '../services/auth_service.dart';

class AuthRepository {
  static const _keyUser = 'auth_user';

  final AuthService _authService;
  final SharedPreferences _prefs;
  final Dio _dio;

  AuthRepository(this._authService, this._prefs, this._dio);

  // ── Session ──────────────────────────────────────────────────────────────

  AuthUser? get currentUser {
    final raw = _prefs.getString(_keyUser);
    if (raw == null) return null;
    try {
      return AuthUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // ── Email Auth ────────────────────────────────────────────────────────────

  Future<AuthUser> loginWithEmail(String email, String password) async {
    final cred = await _authService.signInWithEmail(email, password);
    return _syncWithNeon(cred, password: password);  // ← thêm password
  }

  Future<AuthUser> registerWithEmail(
      String email, String password, String fullName) async {
    final cred = await _authService.createUserWithEmail(email, password);
    await _authService.updateDisplayName(fullName);
    return _syncWithNeon(cred, displayName: fullName, password: password);  // ← thêm password
  }
  // ── Phone Auth ─────────────────────────────────────────────────────────────

  /// Gửi OTP. Kết quả qua callbacks vì Firebase SMS không dùng Future trực tiếp.
  Future<void> sendPhoneOTP(
    String phoneNumber, {
    required void Function(String verificationId) onCodeSent,
    required void Function(String error) onFailed,
    void Function(PhoneAuthCredential credential)? onAutoVerified,
  }) {
    return _authService.sendOTP(
      phoneNumber,
      onCodeSent: onCodeSent,
      onFailed: onFailed,
      onAutoVerified: onAutoVerified,
    );
  }

  Future<AuthUser> confirmPhoneOTP(
      String verificationId, String smsCode) async {
    final cred = await _authService.confirmOTP(verificationId, smsCode);
    return _syncWithNeon(cred);
  }

  /// Dùng khi Firebase tự xác minh OTP (Android auto-read SMS).
  Future<AuthUser> signInWithPhoneCredential(
      PhoneAuthCredential credential) async {
    final cred = await _authService.signInWithCredential(credential);
    return _syncWithNeon(cred);
  }

  // ── Logout ────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    await Future.wait([
      _authService.signOut(),
      _prefs.remove(_keyUser),
    ]);
    _dio.options.headers.remove('Authorization');
  }

  // ── Private ───────────────────────────────────────────────────────────────

  /// Sau khi Firebase auth thành công → POST /auth/firebase/sync
  /// Backend verify Firebase ID token → upsert user vào Neon PostgreSQL → trả về user data.
  Future<AuthUser> _syncWithNeon(
      UserCredential userCred, {
        String? displayName,
        String? password,  // ← thêm parameter này
      }) async {
    final firebaseUser = userCred.user!;
    final idToken = await firebaseUser.getIdToken() ?? '';

    try {
      late Response res;

      if (firebaseUser.phoneNumber != null) {
        // Phone login → gửi id_token
        res = await _dio.post(
          '${AppConstants.baseUrl}/auth/phone/login',
          data: {'id_token': idToken},
        );
      } else {
        // Email login → gửi email + password
        res = await _dio.post(
          '${AppConstants.baseUrl}/auth/login',
          data: {
            'email': firebaseUser.email ?? '',
            'password': password ?? '',
          },
        );
      }

      final user = AuthUser.fromJson(res.data as Map<String, dynamic>);
      _persistUser(user);
      return user;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  void _persistUser(AuthUser user) {
    _prefs.setString(_keyUser, jsonEncode(user.toJson()));
    _dio.options.headers['Authorization'] = 'Bearer ${user.accessToken}';
  }

  ApiException _mapDioError(DioException e) {
    final code = e.response?.statusCode;
    final data = e.response?.data;
    final msg = (data is Map
            ? data['detail'] ?? data['message']
            : null)
        ?.toString() ??
        e.message ??
        'Lỗi kết nối server';
    return ApiException(message: msg, statusCode: code);
  }


  Future<void> addCamera({required String cameraId, String? label}) async {
    await _dio.post(
      '${AppConstants.baseUrl}/auth/cameras',
      data: {
        'camera_id': cameraId,
        if (label != null) 'label': label,
      },
    );
  }

  Future<void> removeCamera(String cameraId) async {
    await _dio.delete('${AppConstants.baseUrl}/auth/cameras/$cameraId');
  }

  Future<List<dynamic>> getCameras() async {
    final res = await _dio.get('${AppConstants.baseUrl}/auth/cameras');
    return res.data as List<dynamic>;
  }
}
