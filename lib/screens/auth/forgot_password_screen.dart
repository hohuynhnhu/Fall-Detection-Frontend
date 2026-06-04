import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'widgets/auth_button.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/auth_text_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _obscureNewPass = true;
  bool _obscureConfirmPass = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty ||
        !RegExp(r'^[\w.+-]+@[\w-]+\.[a-z]{2,}$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nhập email hợp lệ')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    await context.read<AuthProvider>().forgotPassword(email);
  }

  Future<void> _resetPassword() async {
    final otp = _otpCtrl.text.trim();
    final newPass = _newPassCtrl.text;
    final confirmPass = _confirmPassCtrl.text;

    if (otp.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nhập mã OTP')),
      );
      return;
    }
    if (newPass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mật khẩu tối thiểu 6 ký tự')),
      );
      return;
    }
    if (newPass != confirmPass) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mật khẩu xác nhận không khớp')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await context.read<AuthProvider>().resetPassword(otp, newPass);
    if (ok && mounted) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/login');
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đặt lại mật khẩu thành công. Vui lòng đăng nhập.'),
        ),
      );
    }
  }

  void _goBack() {
    context.read<AuthProvider>().resetForgotPasswordState();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF111827)),
          onPressed: _goBack,
        ),
      ),
      body: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const Text(
                    'Quên mật khẩu',
                    style: TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    auth.isResetOtpSent
                        ? 'Nhập mã OTP đã gửi tới ${auth.forgotEmail} và mật khẩu mới.'
                        : 'Nhập email để nhận mã OTP đặt lại mật khẩu.',
                    style: const TextStyle(
                        color: Color(0xFF6B7280), fontSize: 14, height: 1.5),
                  ),
                  const SizedBox(height: 32),
                  if (auth.errorMessage != null) ...[
                    AuthErrorBanner(
                      message: auth.errorMessage!,
                      onDismiss: auth.clearError,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (!auth.isResetOtpSent) ...[
                    AuthTextField(
                      controller: _emailCtrl,
                      label: 'Email',
                      hint: 'admin@hospital.vn',
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: Icons.mail_outline_rounded,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _sendOtp(),
                    ),
                    const SizedBox(height: 24),
                    AuthButton(
                      label: 'Gửi mã OTP',
                      isLoading: auth.isLoading,
                      onPressed: _sendOtp,
                    ),
                  ] else ...[
                    AuthTextField(
                      controller: _otpCtrl,
                      label: 'Mã OTP',
                      hint: 'Nhập mã từ email',
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.sms_outlined,
                    ),
                    const SizedBox(height: 14),
                    AuthTextField(
                      controller: _newPassCtrl,
                      label: 'Mật khẩu mới',
                      hint: '••••••••',
                      obscureText: _obscureNewPass,
                      prefixIcon: Icons.lock_outline_rounded,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureNewPass
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: const Color(0xFF6B7280),
                          size: 20,
                        ),
                        onPressed: () =>
                            setState(() => _obscureNewPass = !_obscureNewPass),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AuthTextField(
                      controller: _confirmPassCtrl,
                      label: 'Xác nhận mật khẩu',
                      hint: '••••••••',
                      obscureText: _obscureConfirmPass,
                      prefixIcon: Icons.lock_outline_rounded,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _resetPassword(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPass
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: const Color(0xFF6B7280),
                          size: 20,
                        ),
                        onPressed: () => setState(
                            () => _obscureConfirmPass = !_obscureConfirmPass),
                      ),
                    ),
                    const SizedBox(height: 24),
                    AuthButton(
                      label: 'Đặt lại mật khẩu',
                      isLoading: auth.isLoading,
                      onPressed: _resetPassword,
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: auth.isLoading
                            ? null
                            : () {
                                context
                                    .read<AuthProvider>()
                                    .resetForgotPasswordState();
                                _otpCtrl.clear();
                                _newPassCtrl.clear();
                                _confirmPassCtrl.clear();
                              },
                        child: const Text(
                          'Gửi lại OTP',
                          style: TextStyle(
                              color: Color(0xFF6B7280), fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
