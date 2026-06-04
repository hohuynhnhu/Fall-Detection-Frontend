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
    await _authService.signInWithEmail(email, password);
    try {
      final res = await _dio.post(
        '${AppConstants.baseUrl}/auth/login',
        data: {'email': email, 'password': password},
      );
      final user = AuthUser.fromJson(res.data as Map<String, dynamic>);
      _persistUser(user);
      return user;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<AuthUser> registerWithEmail(
      String email, String password, String fullName) async {
    await _authService.createUserWithEmail(email, password);
    await _authService.updateDisplayName(fullName);
    try {
      final res = await _dio.post(
        '${AppConstants.baseUrl}/auth/register',
        data: {
          'email': email,
          'password': password,
          'display_name': fullName,
        },
      );
      final user = AuthUser.fromJson(res.data as Map<String, dynamic>);
      _persistUser(user);
      return user;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  // ── Profile ───────────────────────────────────────────────────────────────

  Future<AuthUser> getMe() async {
    try {
      final res = await _dio.get('${AppConstants.baseUrl}/auth/me');
      return AuthUser.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<AuthUser?> refreshUser() async {
    try {
      final fresh = await getMe();
      _persistUser(fresh);
      return fresh;
    } catch (_) {
      return null;
    }
  }

  Future<void> changePassword(String newPassword) async {
    try {
      await _dio.post(
        '${AppConstants.baseUrl}/auth/change-password',
        data: {'new_password': newPassword},
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<AuthUser> updateProfile({String? displayName, String? avatarUrl}) async {
    try {
      final res = await _dio.patch(
        '${AppConstants.baseUrl}/auth/profile',
        data: {
          if (displayName != null) 'display_name': displayName,
          if (avatarUrl != null) 'avatar_url': avatarUrl,
        },
      );
      final user = AuthUser.fromJson(res.data as Map<String, dynamic>);
      _persistUser(user);
      return user;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  // ── Forgot / Reset password ───────────────────────────────────────────────

  Future<void> forgotPassword(String email) async {
    try {
      await _dio.post(
        '${AppConstants.baseUrl}/auth/forgot-password',
        data: {'email': email},
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<void> resetPassword(
      String email, String otp, String newPassword) async {
    try {
      await _dio.post(
        '${AppConstants.baseUrl}/auth/reset-password',
        data: {
          'email': email,
          'code': otp,
          'new_password': newPassword,
        },
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  // ── Phone Auth ─────────────────────────────────────────────────────────────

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
    return _syncPhoneWithBackend(cred);
  }

  Future<AuthUser> signInWithPhoneCredential(
      PhoneAuthCredential credential) async {
    final cred = await _authService.signInWithCredential(credential);
    return _syncPhoneWithBackend(cred);
  }

  Future<AuthUser> _syncPhoneWithBackend(UserCredential userCred) async {
    final idToken = await userCred.user?.getIdToken() ?? '';
    try {
      final res = await _dio.post(
        '${AppConstants.baseUrl}/auth/phone/login',
        data: {'id_token': idToken},
      );
      final user = AuthUser.fromJson(res.data as Map<String, dynamic>);
      _persistUser(user);
      return user;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  // ── Logout ────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    try {
      await _dio.post('${AppConstants.baseUrl}/auth/logout');
    } catch (_) {}
    await Future.wait([
      _authService.signOut(),
      _prefs.remove(_keyUser),
    ]);
  }

  // ── Camera management ─────────────────────────────────────────────────────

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

  // ── Private ───────────────────────────────────────────────────────────────

  void _persistUser(AuthUser user) {
    _prefs.setString(_keyUser, jsonEncode(user.toJson()));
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
}
