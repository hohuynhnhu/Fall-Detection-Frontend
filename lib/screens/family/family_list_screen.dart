import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/family_member.dart';
import '../../providers/family_member_provider.dart';

class FamilyListScreen extends StatefulWidget {
  const FamilyListScreen({super.key});

  @override
  State<FamilyListScreen> createState() => _FamilyListScreenState();
}

class _FamilyListScreenState extends State<FamilyListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FamilyMemberProvider>().loadMembers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thành viên gia đình'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.face_rounded),
            tooltip: 'Lịch sử nhận diện',
            onPressed: () => context.push('/settings/family/face-logs'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.push('/settings/family/register');
          if (mounted) context.read<FamilyMemberProvider>().loadMembers();
        },
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Thêm thành viên'),
      ),
      body: Consumer<FamilyMemberProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && provider.members.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline,
                      size: 48, color: theme.colorScheme.error),
                  const SizedBox(height: 12),
                  Text(provider.error!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => provider.loadMembers(),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            );
          }

          if (provider.members.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.people_outline,
                      size: 64,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.3)),
                  const SizedBox(height: 16),
                  Text(
                    'Chưa có thành viên nào',
                    style: theme.textTheme.bodyLarge?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Nhấn nút + để thêm thành viên',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.4)),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.only(top: 8, bottom: 88),
            itemCount: provider.members.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 72),
            itemBuilder: (context, index) {
              final member = provider.members[index];
              return Dismissible(
                key: ValueKey(member.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: theme.colorScheme.error,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete_outline, color: Colors.white),
                ),
                confirmDismiss: (_) async {
                  return await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Xóa thành viên'),
                      content: Text(
                          'Bạn có chắc muốn xóa ${member.name} khỏi danh sách không?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Hủy'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: FilledButton.styleFrom(
                              backgroundColor: theme.colorScheme.error),
                          child: const Text('Xóa'),
                        ),
                      ],
                    ),
                  );
                },
                onDismissed: (_) async {
                  final ok = await provider.deleteMember(member.id);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(ok
                        ? '${member.name} đã bị xóa'
                        : 'Xóa thất bại: ${provider.error}'),
                    backgroundColor:
                        ok ? null : theme.colorScheme.error,
                  ));
                },
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: _FaceAvatar(
                    name: member.name,
                    imageUrl: member.faceImageUrl,
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          member.name,
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (member.isPatient)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Bệnh nhân',
                            style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onErrorContainer),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Text(
                    member.relationship,
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                  trailing: Switch(
                    value: member.notifyOnFall,
                    onChanged: (v) =>
                        provider.updateMember(member.id, notifyOnFall: v),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _FaceAvatar extends StatelessWidget {
  final String name;
  final String? imageUrl;

  const _FaceAvatar({required this.name, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 24,
        backgroundImage: CachedNetworkImageProvider(imageUrl!),
      );
    }
    return CircleAvatar(
      radius: 24,
      backgroundColor: theme.colorScheme.primaryContainer,
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: theme.textTheme.titleMedium
            ?.copyWith(color: theme.colorScheme.onPrimaryContainer),
      ),
    );
  }
}
