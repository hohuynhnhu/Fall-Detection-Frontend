import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/family_member_provider.dart';
import '../../services/cloudinary_service.dart';

class FamilyRegisterScreen extends StatefulWidget {
  const FamilyRegisterScreen({super.key});

  @override
  State<FamilyRegisterScreen> createState() => _FamilyRegisterScreenState();
}

class _FamilyRegisterScreenState extends State<FamilyRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _relationshipCtrl = TextEditingController();
  final _cameraIdCtrl = TextEditingController(text: 'cam_0');

  bool _isPatient = false;
  XFile? _pickedFile;
  bool _uploading = false;
  String? _uploadError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _relationshipCtrl.dispose();
    _cameraIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 800,
    );
    if (file != null) setState(() => _pickedFile = file);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pickedFile == null) {
      setState(() => _uploadError = 'Vui lòng chọn ảnh khuôn mặt');
      return;
    }

    setState(() {
      _uploading = true;
      _uploadError = null;
    });

    try {
      final cloudinary = context.read<CloudinaryService>();
      final url = await cloudinary.uploadImage(_pickedFile!);

      if (!mounted) return;

      final provider = context.read<FamilyMemberProvider>();
      final ok = await provider.registerMember(
        name: _nameCtrl.text.trim(),
        relationship: _relationshipCtrl.text.trim(),
        isPatient: _isPatient,
        cameraId: _cameraIdCtrl.text.trim().isEmpty
            ? 'cam_0'
            : _cameraIdCtrl.text.trim(),
        faceImageUrl: url,
      );

      if (!mounted) return;
      if (ok) {
        context.pop();
      } else {
        setState(() => _uploadError = provider.error);
      }
    } catch (e) {
      if (mounted) {
        setState(() =>
            _uploadError = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Chụp ảnh'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn từ thư viện'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBusy = context.watch<FamilyMemberProvider>().isSaving || _uploading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thêm thành viên'),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Face image picker
              Center(
                child: GestureDetector(
                  onTap: isBusy ? null : _showImageSourceSheet,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.surfaceContainerHigh,
                          border: Border.all(
                            color: _uploadError != null &&
                                    _pickedFile == null
                                ? theme.colorScheme.error
                                : theme.colorScheme.outline,
                            width: 2,
                          ),
                          image: _pickedFile != null
                              ? DecorationImage(
                                  image: FileImage(File(_pickedFile!.path)),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _pickedFile == null
                            ? Icon(
                                Icons.add_a_photo_outlined,
                                size: 40,
                                color: theme.colorScheme.onSurfaceVariant,
                              )
                            : null,
                      ),
                      if (_pickedFile != null)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.edit,
                                size: 16, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (_uploadError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _uploadError!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),

              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Họ và tên *',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Vui lòng nhập tên'
                    : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _relationshipCtrl,
                decoration: const InputDecoration(
                  labelText: 'Quan hệ *',
                  hintText: 'Vd: Con trai, Vợ, Mẹ...',
                  prefixIcon: Icon(Icons.people_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Vui lòng nhập quan hệ'
                    : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _cameraIdCtrl,
                decoration: const InputDecoration(
                  labelText: 'Camera ID',
                  hintText: 'cam_0',
                  prefixIcon: Icon(Icons.videocam_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              Card(
                child: SwitchListTile(
                  title: const Text('Là bệnh nhân'),
                  subtitle: const Text(
                      'Bật nếu người này cần được theo dõi té ngã'),
                  value: _isPatient,
                  onChanged: isBusy ? null : (v) => setState(() => _isPatient = v),
                ),
              ),
              const SizedBox(height: 32),

              FilledButton.icon(
                onPressed: isBusy ? null : _submit,
                icon: isBusy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_rounded),
                label: Text(isBusy ? 'Đang lưu...' : 'Lưu thành viên'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
