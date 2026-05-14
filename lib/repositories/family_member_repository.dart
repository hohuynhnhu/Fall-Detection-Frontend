import '../models/family_member.dart';
import '../services/api_service.dart';

class FamilyMemberRepository {
  final ApiService _api;

  const FamilyMemberRepository(this._api);

  Future<List<FamilyMember>> getAll() async {
    final data = await _api.get('/family-members') as List<dynamic>;
    return data.cast<Map<String, dynamic>>().map(FamilyMember.fromJson).toList();
  }

  Future<FamilyMember> add(FamilyMember member) async {
    final data = await _api.post('/family-members', member.toJson()) as Map<String, dynamic>;
    return FamilyMember.fromJson(data);
  }

  Future<void> remove(String id) async {
    await _api.delete('/family-members/$id');
  }
}
