import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/emergency_contact.dart';
import '../../providers/contact_provider.dart';

const _relations = [
  'con', 'vợ', 'chồng', 'anh', 'chị', 'em', 'bố', 'mẹ', 'bạn bè', 'khác'
];

const _relationColors = {
  'con': Color(0xFF1565C0),
  'vợ': Color(0xFFAD1457),
  'chồng': Color(0xFF6A1B9A),
  'anh': Color(0xFF2E7D32),
  'chị': Color(0xFF880E4F),
  'em': Color(0xFF0D47A1),
  'bố': Color(0xFFE65100),
  'mẹ': Color(0xFFBF360C),
  'bạn bè': Color(0xFF00695C),
  'khác': Color(0xFF546E7A),
};

Color _avatarColor(String relation) =>
    _relationColors[relation] ?? const Color(0xFF546E7A);

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ContactProvider>().loadContacts();
    });
  }

  // ── Navigation helpers ──────────────────────────────────────────────────────

  Future<void> _showAddSheet() async {
    final provider = context.read<ContactProvider>();
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ContactFormSheet(
        onSave: (name, phone, relation) =>
            provider.addContact(name, phone, relation),
      ),
    );
    if (name != null && mounted) _showSnack('Đã thêm số $name');
  }

  Future<void> _showEditSheet(EmergencyContact contact) async {
    final provider = context.read<ContactProvider>();
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ContactFormSheet(
        contact: contact,
        onSave: (name, phone, relation) =>
            provider.updateContact(contact.id, name, phone, relation),
      ),
    );
    if (name != null && mounted) _showSnack('Đã cập nhật');
  }

  void _showOptionsMenu(EmergencyContact contact) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Sửa'),
              onTap: () {
                Navigator.pop(ctx);
                _showEditSheet(contact);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error),
              title: Text(
                'Xóa',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _confirmDelete(contact);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(EmergencyContact contact) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Xóa số ${contact.name}?'),
        content: const Text(
          'Số này sẽ không nhận được thông báo khi có sự cố.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final err =
        await context.read<ContactProvider>().deleteContact(contact.id);
    if (!mounted) return;
    if (err != null) {
      _showSnack(err, success: false);
    } else {
      _showSnack('Đã xóa số ${contact.name}');
    }
  }

  void _showSnack(String message, {bool success = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success
            ? Colors.green
            : Theme.of(context).colorScheme.error,
      ),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Số nhận thông báo'),
        centerTitle: false,
      ),
      body: Consumer<ContactProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.contacts.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && provider.contacts.isEmpty) {
            return _ErrorView(
              error: provider.error!,
              onRetry: provider.loadContacts,
            );
          }

          final contacts = provider.contacts;

          return RefreshIndicator(
            onRefresh: provider.loadContacts,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _HeaderBadge(count: contacts.length),
                ),
                if (contacts.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyState(),
                  )
                else
                  SliverList.separated(
                    itemCount: contacts.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final contact = contacts[i];
                      return _ContactTile(
                        contact: contact,
                        onToggle: (v) async {
                          final err = await provider.toggleActive(
                            contact.id,
                            isActive: v,
                          );
                          if (err != null && ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                              content: Text(err),
                              backgroundColor:
                                  Theme.of(ctx).colorScheme.error,
                            ));
                          }
                        },
                        onLongPress: () => _showOptionsMenu(contact),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: Consumer<ContactProvider>(
        builder: (context, provider, _) {
          final isFull = provider.contacts.length >= 5;
          return FloatingActionButton(
            tooltip: isFull ? 'Đã đạt tối đa 5 số' : 'Thêm số mới',
            backgroundColor:
                isFull ? Theme.of(context).colorScheme.surfaceContainerHighest : null,
            foregroundColor:
                isFull ? Theme.of(context).colorScheme.onSurfaceVariant : null,
            onPressed: isFull ? null : _showAddSheet,
            child: const Icon(Icons.add),
          );
        },
      ),
    );
  }
}

// ─── Header badge ─────────────────────────────────────────────────────────────

class _HeaderBadge extends StatelessWidget {
  final int count;
  const _HeaderBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.notifications_active_outlined,
              color: theme.colorScheme.primary, size: 20),
          const SizedBox(width: 10),
          Text(
            '$count/5 số đã đăng ký',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Contact tile ─────────────────────────────────────────────────────────────

class _ContactTile extends StatelessWidget {
  final EmergencyContact contact;
  final ValueChanged<bool> onToggle;
  final VoidCallback onLongPress;

  const _ContactTile({
    required this.contact,
    required this.onToggle,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _avatarColor(contact.relation);
    final initial =
        contact.name.isNotEmpty ? contact.name[0].toUpperCase() : '?';

    return ListTile(
      onLongPress: onLongPress,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Opacity(
        opacity: contact.isActive ? 1.0 : 0.4,
        child: CircleAvatar(
          backgroundColor: color,
          child: Text(
            initial,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              contact.name,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: contact.isActive
                    ? null
                    : theme.colorScheme.onSurfaceVariant,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              contact.relation,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      subtitle: Row(
        children: [
          Icon(
            contact.isActive ? Icons.phone : Icons.phone_disabled,
            size: 14,
            color: contact.isActive
                ? Colors.green
                : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            contact.phone,
            style: theme.textTheme.bodySmall?.copyWith(
              color: contact.isActive
                  ? null
                  : theme.colorScheme.onSurfaceVariant,
              decoration:
                  contact.isActive ? null : TextDecoration.lineThrough,
              decorationColor: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      trailing: Switch(
        value: contact.isActive,
        onChanged: onToggle,
      ),
    );
  }
}

// ─── Empty state ─────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.phone_outlined,
              size: 64,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'Chưa có số nào',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Thêm số người thân để nhận thông báo khi có sự cố.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Error view ───────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
          const SizedBox(height: 12),
          Text(error, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Thử lại')),
        ],
      ),
    );
  }
}

// ─── Add / Edit form sheet ────────────────────────────────────────────────────

class _ContactFormSheet extends StatefulWidget {
  final EmergencyContact? contact;
  final Future<String?> Function(String name, String phone, String relation)
      onSave;

  const _ContactFormSheet({this.contact, required this.onSave});

  @override
  State<_ContactFormSheet> createState() => __ContactFormSheetState();
}

class __ContactFormSheetState extends State<_ContactFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late String _relation;
  bool _isSaving = false;
  String? _submitError;

  bool get _isEdit => widget.contact != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.contact?.name ?? '');
    _phoneCtrl = TextEditingController(text: widget.contact?.phone ?? '');
    _relation = widget.contact?.relation ??
        (_relations.contains(widget.contact?.relation)
            ? widget.contact!.relation
            : _relations.first);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _submitError = null;
    });
    final error = await widget.onSave(
      _nameCtrl.text.trim(),
      _phoneCtrl.text.trim(),
      _relation,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, _nameCtrl.text.trim());
    } else {
      setState(() {
        _isSaving = false;
        _submitError = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                // Title row
                Row(
                  children: [
                    Text(
                      _isEdit ? 'Sửa số liên lạc' : 'Thêm số mới',
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Name
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Tên người thân *',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên' : null,
                ),
                const SizedBox(height: 12),
                // Phone
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Số điện thoại *',
                    prefixIcon: Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(),
                    helperText: 'VD: 0912345678',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Vui lòng nhập số điện thoại';
                    }
                    if (!RegExp(r'^(0[35789])[0-9]{8}$').hasMatch(v.trim())) {
                      return 'Số điện thoại không hợp lệ';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                // Relation dropdown
                DropdownButtonFormField<String>(
                  initialValue: _relations.contains(_relation) ? _relation : _relations.first,
                  decoration: const InputDecoration(
                    labelText: 'Quan hệ',
                    prefixIcon: Icon(Icons.people_outline),
                    border: OutlineInputBorder(),
                  ),
                  items: _relations
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _relation = v);
                  },
                ),
                // Error banner
                if (_submitError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline,
                            color: theme.colorScheme.error, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _submitError!,
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            _isSaving ? null : () => Navigator.pop(context),
                        child: const Text('Hủy'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _isSaving ? null : _submit,
                        child: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Lưu'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
