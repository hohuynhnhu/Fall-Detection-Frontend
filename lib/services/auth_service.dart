import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;

  // ── Email / Password ────────────────────────────────────────────────────

  Future<UserCredential> signInWithEmail(
      String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
          email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapFirebaseError(e));
    }
  }

  Future<UserCredential> createUserWithEmail(
      String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapFirebaseError(e));
    }
  }

  Future<void> updateDisplayName(String name) async {
    await _auth.currentUser?.updateDisplayName(name);
  }

  // ── Phone / OTP ─────────────────────────────────────────────────────────

  /// Gửi OTP qua SMS. Kết quả trả về qua callbacks (Firebase không dùng Future trực tiếp).
  Future<void> sendOTP(
    String phoneNumber, {
    required void Function(String verificationId) onCodeSent,
    required void Function(String error) onFailed,
    void Function(PhoneAuthCredential credential)? onAutoVerified,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (credential) {
        onAutoVerified?.call(credential);
      },
      verificationFailed: (e) => onFailed(_mapFirebaseError(e)),
      codeSent: (verificationId, _) => onCodeSent(verificationId),
      codeAutoRetrievalTimeout: (_) {},
      timeout: const Duration(seconds: 60),
    );
  }

  Future<UserCredential> confirmOTP(
      String verificationId, String smsCode) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      return await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapFirebaseError(e));
    }
  }

  Future<UserCredential> signInWithCredential(AuthCredential cred) async {
    try {
      return await _auth.signInWithCredential(cred);
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapFirebaseError(e));
    }
  }

  // ── Common ──────────────────────────────────────────────────────────────

  Future<String> getIdToken() async {
    final token = await _auth.currentUser?.getIdToken();
    if (token == null) throw Exception('Chưa đăng nhập');
    return token;
  }

  Future<void> signOut() => _auth.signOut();

  User? get currentUser => _auth.currentUser;

  // ── Error mapping ────────────────────────────────────────────────────────

  String _mapFirebaseError(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-phone-number' => 'Số điện thoại không hợp lệ',
      'too-many-requests' => 'Quá nhiều yêu cầu, vui lòng thử lại sau',
      'invalid-verification-code' => 'Mã OTP không đúng',
      'session-expired' => 'Phiên OTP đã hết hạn, vui lòng gửi lại',
      'user-not-found' => 'Tài khoản không tồn tại',
      'wrong-password' => 'Mật khẩu không đúng',
      'email-already-in-use' => 'Email đã được đăng ký',
      'weak-password' => 'Mật khẩu quá yếu (tối thiểu 6 ký tự)',
      'invalid-email' => 'Email không hợp lệ',
      'user-disabled' => 'Tài khoản đã bị vô hiệu hóa',
      'network-request-failed' => 'Lỗi kết nối mạng',
      _ => e.message ?? 'Lỗi xác thực Firebase',
    };
  }
}
