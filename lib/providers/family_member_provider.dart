import 'package:flutter/foundation.dart';
import '../models/family_member.dart';
import '../repositories/family_member_repository.dart';

class FamilyMemberProvider extends ChangeNotifier {
  final FamilyMemberRepository _repository;

  List<FamilyMember> _members = [];
  bool _isLoading = false;
  String? _error;

  List<FamilyMember> get members => List.unmodifiable(_members);
  bool get isLoading => _isLoading;
  String? get error => _error;

  FamilyMemberProvider(this._repository);

  Future<void> loadMembers() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _members = await _repository.getAll();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addMember({
    required String name,
    required String phoneNumber,
    String? email,
    required String relationship,
    required bool notifyOnFall,
  }) async {
    _error = null;
    try {
      final member = FamilyMember(
        id: '',
        name: name,
        phoneNumber: phoneNumber,
        email: email,
        relationship: relationship,
        notifyOnFall: notifyOnFall,
        createdAt: DateTime.now(),
      );
      final created = await _repository.add(member);
      _members = [..._members, created];
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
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
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
