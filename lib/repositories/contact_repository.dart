import 'package:dio/dio.dart';
import '../models/emergency_contact.dart';

class ContactRepository {
  final Dio _dio;

  ContactRepository(this._dio);

  Future<List<EmergencyContact>> getContacts() async {
    final response = await _dio.get('/api/contacts');
    return (response.data as List)
        .cast<Map<String, dynamic>>()
        .map(EmergencyContact.fromJson)
        .toList();
  }

  Future<EmergencyContact> addContact({
    required String name,
    required String phone,
    required String relation,
  }) async {
    try {
      final response = await _dio.post(
        '/api/contacts',
        data: {'name': name, 'phone': phone, 'relation': relation},
      );
      return EmergencyContact.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> toggleContact(int id, {required bool isActive}) async {
    try {
      await _dio.patch('/api/contacts/$id', data: {'is_active': isActive});
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> updateContact(
    int id, {
    required String name,
    required String phone,
    required String relation,
  }) async {
    try {
      await _dio.patch('/api/contacts/$id', data: {'name': name, 'phone': phone, 'relation': relation});
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> deleteContact(int id) async {
    try {
      await _dio.delete('/api/contacts/$id');
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Exception _mapError(DioException e) {
    return switch (e.response?.statusCode) {
      409 => Exception('Số điện thoại đã tồn tại'),
      422 => Exception('Số điện thoại không hợp lệ'),
      400 => Exception('Đã đạt tối đa 5 số'),
      _ => Exception(e.message ?? 'Lỗi không xác định'),
    };
  }
}
