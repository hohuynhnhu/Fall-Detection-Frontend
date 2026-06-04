import 'package:flutter/foundation.dart';
import '../models/emergency_contact.dart';
import '../repositories/contact_repository.dart';

class ContactProvider extends ChangeNotifier {
  final ContactRepository _repository;

  List<EmergencyContact> _contacts = [];
  bool _isLoading = false;
  String? _error;

  List<EmergencyContact> get contacts => List.unmodifiable(_contacts);
  bool get isLoading => _isLoading;
  String? get error => _error;

  ContactProvider(this._repository);

  Future<void> loadContacts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _contacts = await _repository.getContacts();
    } catch (e) {
      _error = _clean(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> addContact(String name, String phone, String relation) async {
    try {
      final contact = await _repository.addContact(
        name: name,
        phone: phone,
        relation: relation,
      );
      _contacts = [..._contacts, contact];
      notifyListeners();
      return null;
    } catch (e) {
      return _clean(e);
    }
  }

  Future<String?> toggleActive(int id, {required bool isActive}) async {
    // Optimistic update — revert on failure
    _contacts = _contacts
        .map((c) => c.id == id ? c.copyWith(isActive: isActive) : c)
        .toList();
    notifyListeners();
    try {
      await _repository.toggleContact(id, isActive: isActive);
      return null;
    } catch (e) {
      _contacts = _contacts
          .map((c) => c.id == id ? c.copyWith(isActive: !isActive) : c)
          .toList();
      notifyListeners();
      return _clean(e);
    }
  }

  Future<String?> updateContact(int id, String name, String phone, String relation) async {
    try {
      await _repository.updateContact(id, name: name, phone: phone, relation: relation);
      _contacts = _contacts
          .map((c) => c.id == id ? c.copyWith(name: name, phone: phone, relation: relation) : c)
          .toList();
      notifyListeners();
      return null;
    } catch (e) {
      return _clean(e);
    }
  }

  Future<String?> deleteContact(int id) async {
    try {
      await _repository.deleteContact(id);
      _contacts = _contacts.where((c) => c.id != id).toList();
      notifyListeners();
      return null;
    } catch (e) {
      return _clean(e);
    }
  }

  String _clean(Object e) =>
      e.toString().replaceFirst('Exception: ', '');
}
