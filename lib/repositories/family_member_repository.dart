import '../models/family_member.dart';
import '../services/api_service.dart';

class FamilyMemberRepository {
  final ApiService _api;

  const FamilyMemberRepository(this._api);

  Future<List<FamilyMember>> getAll() async {
    final res = await _api.get('/family-members');
    final List<dynamic> raw =
        res is List ? res : (res as Map<String, dynamic>)['items'] as List? ?? [];
    return raw.cast<Map<String, dynamic>>().map(FamilyMember.fromJson).toList();
  }

  /// Đăng ký thành viên mới kèm ảnh khuôn mặt (POST /family-members/register).
  Future<FamilyMember> register({
    required String name,
    required String relationship,
    required bool isPatient,
    required String cameraId,
    required String faceImageUrl,
  }) async {
    final data = await _api.post('/family-members/register', {
      'name': name,
      'relationship': relationship,
      'is_patient': isPatient,
      'camera_id': cameraId,
      'face_image_url': faceImageUrl,
    }) as Map<String, dynamic>;
    return FamilyMember.fromJson(data);
  }

  /// PATCH chỉ gửi các field thay đổi.
  Future<void> update(
    String id, {
    String? name,
    String? relationship,
    bool? isPatient,
    String? cameraId,
    bool? notifyOnFall,
  }) async {
    final body = <String, dynamic>{
      if (name != null) 'name': name,
      if (relationship != null) 'relationship': relationship,
      if (isPatient != null) 'is_patient': isPatient,
      if (cameraId != null) 'camera_id': cameraId,
      if (notifyOnFall != null) 'notify_on_fall': notifyOnFall,
    };
    if (body.isEmpty) return;
    await _api.patch('/family-members/$id', body);
  }

  Future<void> remove(String id) async {
    await _api.delete('/family-members/$id');
  }
}
