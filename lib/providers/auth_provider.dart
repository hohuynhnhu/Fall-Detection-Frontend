import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/auth_user.dart';
import '../repositories/auth_repository.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repo;

  AuthStatus _status = AuthStatus.initial;
  AuthUser? _user;
  String? _errorMessage;

  // Phone OTP state
  String? _verificationId;
  bool _codeSent = false;

  AuthProvider(this._repo);

  // ── Getters ──────────────────────────────────────────────────────────────

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isLoading => _status == AuthStatus.loading;
  bool get codeSent => _codeSent;

  // ── Init (restore session on startup) ────────────────────────────────────

  void init() {
    final saved = _repo.currentUser;
    _user = saved;
    _status =
        saved != null ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    notifyListeners();
  }

  // ── Email Auth ────────────────────────────────────────────────────────────

  Future<bool> loginWithEmail(String email, String password) async {
    _setLoading();
    try {
      _user = await _repo.loginWithEmail(email, password);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e);
      return false;
    }
  }

  Future<bool> registerWithEmail(
      String email, String password, String fullName) async {
    _setLoading();
    try {
      _user = await _repo.registerWithEmail(email, password, fullName);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e);
      return false;
    }
  }

  // ── Phone Auth ─────────────────────────────────────────────────────────────

  Future<void> sendPhoneOTP(String phoneNumber) async {
    _setLoading();
    _codeSent = false;
    _verificationId = null;

    await _repo.sendPhoneOTP(
      phoneNumber,
      onCodeSent: (verificationId) {
        _verificationId = verificationId;
        _codeSent = true;
        _status = AuthStatus.unauthenticated;
        notifyListeners();
      },
      onFailed: (error) {
        _setError(error);
      },
      // Firebase tự xác minh (Android auto-read SMS)
      onAutoVerified: (PhoneAuthCredential credential) async {
        try {
          _user = await _repo.signInWithPhoneCredential(credential);
          _codeSent = false;
          _verificationId = null;
          _status = AuthStatus.authenticated;
        } catch (e) {
          _setError(e);
        }
        notifyListeners();
      },
    );
  }

  Future<bool> verifyPhoneOTP(String smsCode) async {
    if (_verificationId == null) {
      _setError('Chưa gửi OTP, vui lòng thử lại');
      return false;
    }
    _setLoading();
    try {
      _user = await _repo.confirmPhoneOTP(_verificationId!, smsCode);
      _verificationId = null;
      _codeSent = false;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e);
      return false;
    }
  }

  void resetPhoneAuth() {
    _verificationId = null;
    _codeSent = false;
    _errorMessage = null;
    notifyListeners();
  }

  // ── Logout ────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    await _repo.logout();
    _user = null;
    _verificationId = null;
    _codeSent = false;
    _errorMessage = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void clearError() {
    _errorMessage = null;
    if (_status != AuthStatus.authenticated) {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  void _setLoading() {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(dynamic e) {
    _errorMessage = e is String
        ? e
        : e.toString().replaceFirst('Exception: ', '');
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  // ── Camera Management ─────────────────────────────────────────────────────

  Future<void> addCamera({required String cameraId, String? label}) async {
    await _repo.addCamera(cameraId: cameraId, label: label);
  }

  Future<void> removeCamera(String cameraId) async {
    await _repo.removeCamera(cameraId);
  }

  Future<List<dynamic>> getCameras() async {
    return await _repo.getCameras();
  }
}
