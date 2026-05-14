// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import '../../providers/live_status_provider.dart';
// import '../dashboard/widgets/live_status_card.dart';
//
// class CameraListScreen extends StatelessWidget {
//   const CameraListScreen({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Cameras')),
//       body: Consumer<LiveStatusProvider>(
//         builder: (context, provider, _) {
//           final cameras = provider.cameraStates;
//           if (cameras.isEmpty) {
//             return const Center(child: Text('No cameras connected'));
//           }
//           return GridView.builder(
//             padding: const EdgeInsets.all(16),
//             gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
//               maxCrossAxisExtent: 300,
//               crossAxisSpacing: 12,
//               mainAxisSpacing: 12,
//               childAspectRatio: 1.1,
//             ),
//             itemCount: cameras.length,
//             itemBuilder: (_, i) => LiveStatusCard(cameraState: cameras[i]),
//           );
//         },
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/live_status_provider.dart';
import '../dashboard/widgets/live_status_card.dart';

class CameraListScreen extends StatelessWidget {
  const CameraListScreen({super.key});

  void _showAddCameraDialog(BuildContext context) {
    final cameraIdController = TextEditingController();
    final labelController    = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm Camera'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: cameraIdController,
              decoration: const InputDecoration(
                labelText: 'Camera ID',
                hintText: 'cam_0',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: labelController,
              decoration: const InputDecoration(
                labelText: 'Tên camera',
                hintText: 'Phòng khách',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () async {
              final cameraId = cameraIdController.text.trim();
              if (cameraId.isEmpty) return;
              Navigator.pop(ctx);
              try {
                await context.read<AuthProvider>().addCamera(
                  cameraId: cameraId,
                  label: labelController.text.trim().isEmpty
                      ? null
                      : labelController.text.trim(),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đã thêm camera'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Lỗi: $e')),
                  );
                }
              }
            },
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cameras')),
      body: Consumer<LiveStatusProvider>(
        builder: (context, provider, _) {
          final cameras = provider.cameraStates;
          if (cameras.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.videocam_off, size: 64, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text('No cameras connected'),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => _showAddCameraDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Thêm Camera'),
                  ),
                ],
              ),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 300,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.1,
            ),
            itemCount: cameras.length,
            itemBuilder: (_, i) => LiveStatusCard(cameraState: cameras[i]),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddCameraDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
