import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _nameCtrl.text = user?.fullName ?? '';
    // Làm mới dữ liệu user từ server
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<AuthProvider>().refreshUser();
      if (mounted) {
        final freshName = context.read<AuthProvider>().user?.fullName ?? '';
        if (freshName.isNotEmpty) _nameCtrl.text = freshName;
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tên không được để trống')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final ok =
        await context.read<AuthProvider>().updateProfile(displayName: name);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Đã cập nhật thông tin' : 'Cập nhật thất bại'),
        backgroundColor: ok ? Colors.green : Theme.of(context).colorScheme.error,
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final newPassCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    var obscureNew = true;
    var obscureConfirm = true;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: const Text('Đổi mật khẩu'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: newPassCtrl,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu mới',
                    suffixIcon: IconButton(
                      icon: Icon(obscureNew
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () =>
                          setDialogState(() => obscureNew = !obscureNew),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmCtrl,
                  obscureText: obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Xác nhận mật khẩu',
                    suffixIcon: IconButton(
                      icon: Icon(obscureConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => setDialogState(
                          () => obscureConfirm = !obscureConfirm),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              Consumer<AuthProvider>(
                builder: (_, auth, __) => FilledButton(
                  onPressed: auth.isProfileLoading
                      ? null
                      : () async {
                          final newPass = newPassCtrl.text;
                          if (newPass.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('Mật khẩu tối thiểu 6 ký tự')),
                            );
                            return;
                          }
                          if (newPass != confirmCtrl.text) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Mật khẩu không khớp')),
                            );
                            return;
                          }
                          final ok = await context
                              .read<AuthProvider>()
                              .changePasswordSafe(newPass);
                          if (!ok) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(auth.errorMessage ??
                                      'Đổi mật khẩu thất bại'),
                                  backgroundColor:
                                      Theme.of(context).colorScheme.error,
                                ),
                              );
                            }
                            return;
                          }
                          // Đổi mật khẩu thành công → đăng xuất rồi về login
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            await context.read<AuthProvider>().logout();
                          }
                        },
                  child: auth.isProfileLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Xác nhận'),
                ),
              ),
            ],
          );
        },
      ),
    );

    newPassCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc muốn đăng xuất không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<AuthProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài khoản'),
        centerTitle: false,
      ),
      body: Consumer<AuthProvider>(
        builder: (_, auth, __) {
          final user = auth.user;
          final displayName = user?.fullName?.trim().isNotEmpty == true
              ? user!.fullName!
              : (user?.email ?? '?');
          final initials =
              displayName.isEmpty ? '?' : displayName[0].toUpperCase();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Avatar ────────────────────────────────────────────────────
              Center(
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: theme.colorScheme.primary,
                      child: Text(
                        initials,
                        style: const TextStyle(
                            fontSize: 34,
                            color: Colors.white,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      displayName,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (user?.role != null) ...[
                      const SizedBox(height: 6),
                      Chip(
                        label: Text(user!.role!,
                            style: theme.textTheme.labelSmall),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Thông tin tài khoản ────────────────────────────────────────
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      vertical: 8, horizontal: 0),
                  child: Column(
                    children: [
                      _InfoRow(
                        icon: Icons.person_outline,
                        label: 'Họ và tên',
                        value: user?.fullName?.isNotEmpty == true
                            ? user!.fullName!
                            : '—',
                      ),
                      const Divider(height: 1, indent: 56),
                      _InfoRow(
                        icon: Icons.mail_outline_rounded,
                        label: 'Email đăng ký',
                        value: user?.email.isNotEmpty == true
                            ? user!.email
                            : '—',
                      ),
                      if (user?.phoneNumber?.isNotEmpty == true) ...[
                        const Divider(height: 1, indent: 56),
                        _InfoRow(
                          icon: Icons.phone_outlined,
                          label: 'Số điện thoại',
                          value: user!.phoneNumber!,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Chỉnh sửa tên ─────────────────────────────────────────────
              // Card(
              //   child: Padding(
              //     padding: const EdgeInsets.all(16),
              //     child: Column(
              //       crossAxisAlignment: CrossAxisAlignment.start,
              //       children: [
              //         Text(
              //           'Chỉnh sửa tên',
              //           style: theme.textTheme.titleSmall
              //               ?.copyWith(fontWeight: FontWeight.w700),
              //         ),
              //         const SizedBox(height: 12),
              //         TextField(
              //           controller: _nameCtrl,
              //           decoration: InputDecoration(
              //             hintText: 'Nhập họ và tên',
              //             prefixIcon:
              //                 const Icon(Icons.drive_file_rename_outline,
              //                     size: 20),
              //             border: OutlineInputBorder(
              //               borderRadius: BorderRadius.circular(12),
              //             ),
              //             contentPadding: const EdgeInsets.symmetric(
              //                 horizontal: 16, vertical: 14),
              //           ),
              //         ),
              //         const SizedBox(height: 12),
              //         SizedBox(
              //           width: double.infinity,
              //           child: FilledButton.icon(
              //             onPressed:
              //                 auth.isProfileLoading ? null : _saveProfile,
              //             icon: auth.isProfileLoading
              //                 ? const SizedBox(
              //                     width: 16,
              //                     height: 16,
              //                     child: CircularProgressIndicator(
              //                         strokeWidth: 2, color: Colors.white),
              //                   )
              //                 : const Icon(Icons.save_rounded, size: 18),
              //             label: const Text('Lưu thay đổi'),
              //           ),
              //         ),
              //       ],
              //     ),
              //   ),
              // ),
              // const SizedBox(height: 8),

              // ── Đổi mật khẩu ──────────────────────────────────────────────
              Card(
                child: ListTile(
                  leading: Icon(Icons.lock_outline,
                      color: theme.colorScheme.primary, size: 22),
                  title: const Text('Đổi mật khẩu'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showChangePasswordDialog,
                ),
              ),
              const SizedBox(height: 8),

              // ── Đăng xuất ─────────────────────────────────────────────────
              Card(
                child: ListTile(
                  leading: Icon(Icons.logout,
                      color: theme.colorScheme.error, size: 22),
                  title: Text(
                    'Đăng xuất',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  onTap: _logout,
                ),
              ),
              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }
}

// ── Info row ──────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
