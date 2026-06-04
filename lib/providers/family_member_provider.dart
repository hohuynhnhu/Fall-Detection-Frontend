import 'package:flutter/foundation.dart';
import '../models/family_member.dart';
import '../repositories/family_member_repository.dart';

class FamilyMemberProvider extends ChangeNotifier {
  final FamilyMemberRepository _repository;

  List<FamilyMember> _members = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;

  List<FamilyMember> get members => List.unmodifiable(_members);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  FamilyMemberProvider(this._repository);

  Future<void> loadMembers() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _members = await _repository.getAll();
    } catch (e) {
      _error = _clean(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> registerMember({
    required String name,
    required String relationship,
    required bool isPatient,
    String cameraId = 'cam_0',
    required String faceImageUrl,
  }) async {
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      final created = await _repository.register(
        name: name,
        relationship: relationship,
        isPatient: isPatient,
        cameraId: cameraId,
        faceImageUrl: faceImageUrl,
      );
      _members = [..._members, created];
      return true;
    } catch (e) {
      _error = _clean(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<String?> updateMember(
    String id, {
    String? name,
    String? relationship,
    bool? isPatient,
    String? cameraId,
    bool? notifyOnFall,
  }) async {
    _error = null;
    try {
      await _repository.update(id,
          name: name,
          relationship: relationship,
          isPatient: isPatient,
          cameraId: cameraId,
          notifyOnFall: notifyOnFall);
      _members = _members.map((m) {
        if (m.id != id) return m;
        return m.copyWith(
            name: name,
            relationship: relationship,
            isPatient: isPatient,
            cameraId: cameraId,
            notifyOnFall: notifyOnFall);
      }).toList();
      notifyListeners();
      return null;
    } catch (e) {
      _error = _clean(e);
      notifyListeners();
      return _error;
    }
  }

  Future<bool> deleteMember(String id) async {
    _error = null;
    try {
      await _repository.remove(id);
      _members = _members.where((m) => m.id != id).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _error = _clean(e);
      notifyListeners();
      return false;
    }
  }

  String _clean(Object e) {
    final s = e.toString();
    const prefix = 'Exception: ';
    return s.startsWith(prefix) ? s.substring(prefix.length) : s;
  }
}
