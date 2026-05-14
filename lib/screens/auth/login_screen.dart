import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'widgets/auth_button.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/auth_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Email form
  final _emailFormKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscurePass = true;

  // Phone form
  final _phoneFormKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      // Xóa lỗi khi đổi tab
      if (!_tabController.indexIsChanging) {
        context.read<AuthProvider>().clearError();
        if (_tabController.index == 0) {
          context.read<AuthProvider>().resetPhoneAuth();
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  // ── Email submit ──────────────────────────────────────────────────────────

  Future<void> _submitEmail() async {
    if (!_emailFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final success = await context.read<AuthProvider>().loginWithEmail(
          _emailCtrl.text.trim(),
          _passCtrl.text,
        );
    if (success && mounted) context.go('/');
  }

  // ── Phone submit ──────────────────────────────────────────────────────────

  Future<void> _sendOTP() async {
    if (!_phoneFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await context.read<AuthProvider>().sendPhoneOTP(_phoneCtrl.text.trim());
  }

  Future<void> _verifyOTP() async {
    if (_otpCtrl.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nhập đủ 6 chữ số OTP')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final success = await context
        .read<AuthProvider>()
        .verifyPhoneOTP(_otpCtrl.text.trim());
    if (success && mounted) context.go('/');
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                _buildHeader(),
                const SizedBox(height: 40),
                _buildTabBar(),
                const SizedBox(height: 24),
                Consumer<AuthProvider>(
                  builder: (_, auth, __) => Column(
                    children: [
                      if (auth.errorMessage != null) ...[
                        AuthErrorBanner(
                          message: auth.errorMessage!,
                          onDismiss: auth.clearError,
                        ),
                        const SizedBox(height: 16),
                      ],
                      SizedBox(
                        height: 300,
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _EmailTab(
                              formKey: _emailFormKey,
                              emailCtrl: _emailCtrl,
                              passCtrl: _passCtrl,
                              obscurePass: _obscurePass,
                              onTogglePass: () =>
                                  setState(() => _obscurePass = !_obscurePass),
                              isLoading: auth.isLoading,
                              onSubmit: _submitEmail,
                            ),
                            _PhoneTab(
                              formKey: _phoneFormKey,
                              phoneCtrl: _phoneCtrl,
                              otpCtrl: _otpCtrl,
                              codeSent: auth.codeSent,
                              isLoading: auth.isLoading,
                              onSendOTP: _sendOTP,
                              onVerifyOTP: _verifyOTP,
                              onResend: () {
                                _otpCtrl.clear();
                                context.read<AuthProvider>().resetPhoneAuth();
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _buildRegisterLink(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFE53935),
            borderRadius: BorderRadius.circular(12),
          ),
          child:
              const Icon(Icons.shield_outlined, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'FallGuard',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              'Fall Detection System',
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        labelColor: Colors.white,
        unselectedLabelColor: const Color(0xFF6B7280),
        labelStyle:
            const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        indicator: BoxDecoration(
          color: const Color(0xFFE53935),
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        padding: const EdgeInsets.all(4),
        tabs: const [
          Tab(text: 'Email'),
          Tab(text: 'Số điện thoại'),
        ],
      ),
    );
  }

  Widget _buildRegisterLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Chưa có tài khoản?',
          style: TextStyle(color: Color(0xFF6B7280), fontSize: 14),
        ),
        TextButton(
          onPressed: () => context.go('/register'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'Đăng ký',
            style: TextStyle(
              color: Color(0xFFE53935),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Email Tab ─────────────────────────────────────────────────────────────────

class _EmailTab extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailCtrl;
  final TextEditingController passCtrl;
  final bool obscurePass;
  final VoidCallback onTogglePass;
  final bool isLoading;
  final VoidCallback onSubmit;

  const _EmailTab({
    required this.formKey,
    required this.emailCtrl,
    required this.passCtrl,
    required this.obscurePass,
    required this.onTogglePass,
    required this.isLoading,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        children: [
          AuthTextField(
            controller: emailCtrl,
            label: 'Email',
            hint: 'admin@hospital.vn',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icons.mail_outline_rounded,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Nhập email';
              if (!RegExp(r'^[\w.+-]+@[\w-]+\.[a-z]{2,}$')
                  .hasMatch(v.trim())) {
                return 'Email không hợp lệ';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: passCtrl,
            label: 'Mật khẩu',
            hint: '••••••••',
            obscureText: obscurePass,
            prefixIcon: Icons.lock_outline_rounded,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => onSubmit(),
            suffixIcon: IconButton(
              icon: Icon(
                obscurePass
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: const Color(0xFF6B7280),
                size: 20,
              ),
              onPressed: onTogglePass,
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Nhập mật khẩu';
              if (v.length < 6) return 'Tối thiểu 6 ký tự';
              return null;
            },
          ),
          const SizedBox(height: 24),
          AuthButton(
            label: 'Đăng nhập',
            isLoading: isLoading,
            onPressed: onSubmit,
          ),
        ],
      ),
    );
  }
}

// ── Phone Tab ─────────────────────────────────────────────────────────────────

class _PhoneTab extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController phoneCtrl;
  final TextEditingController otpCtrl;
  final bool codeSent;
  final bool isLoading;
  final VoidCallback onSendOTP;
  final VoidCallback onVerifyOTP;
  final VoidCallback onResend;

  const _PhoneTab({
    required this.formKey,
    required this.phoneCtrl,
    required this.otpCtrl,
    required this.codeSent,
    required this.isLoading,
    required this.onSendOTP,
    required this.onVerifyOTP,
    required this.onResend,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthTextField(
            controller: phoneCtrl,
            label: 'Số điện thoại',
            hint: '+84 912 345 678',
            keyboardType: TextInputType.phone,
            prefixIcon: Icons.phone_outlined,
            textInputAction:
                codeSent ? TextInputAction.next : TextInputAction.done,
            onFieldSubmitted: (_) => !codeSent ? onSendOTP() : null,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Nhập số điện thoại';
              if (!RegExp(r'^\+?[0-9]{9,15}$').hasMatch(v.trim())) {
                return 'Số điện thoại không hợp lệ (vd: +84912345678)';
              }
              return null;
            },
          ),
          if (codeSent) ...[
            const SizedBox(height: 14),
            AuthTextField(
              controller: otpCtrl,
              label: 'Mã OTP',
              hint: '6 chữ số',
              keyboardType: TextInputType.number,
              prefixIcon: Icons.sms_outlined,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => onVerifyOTP(),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Nhập mã OTP';
                if (v.length != 6) return 'OTP gồm 6 chữ số';
                return null;
              },
            ),
          ],
          const SizedBox(height: 24),
          if (!codeSent)
            AuthButton(
              label: 'Gửi OTP',
              isLoading: isLoading,
              onPressed: onSendOTP,
            )
          else
            AuthButton(
              label: 'Xác nhận OTP',
              isLoading: isLoading,
              onPressed: onVerifyOTP,
            ),
          if (codeSent) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: isLoading ? null : onResend,
              child: const Text(
                'Gửi lại OTP',
                style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
