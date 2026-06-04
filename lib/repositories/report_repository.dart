import 'package:dio/dio.dart';
import '../models/report.dart';

class ReportRepository {
  final Dio _dio;

  ReportRepository(this._dio);

  Future<Report> createReport({
    required String category,
    required String title,
    required String description,
  }) async {
    try {
      final response = await _dio.post('/reports', data: {
        'category': category,
        'title': title,
        'description': description,
      });
      return Report.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<({List<Report> items, int total, int page, int totalPages})>
      getReports({
    String? status,
    int page = 1,
    int pageSize = 20,
  }) async {
    final response = await _dio.get('/reports', queryParameters: {
      'page': page,
      'page_size': pageSize,
      if (status != null) 'status': status,
    });
    final data = response.data as Map<String, dynamic>;
    return (
      items: (data['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(Report.fromJson)
          .toList(),
      total: data['total'] as int,
      page: data['page'] as int,
      totalPages: data['total_pages'] as int,
    );
  }

  Future<Report> getReport(int id) async {
    final response = await _dio.get('/reports/$id');
    return Report.fromJson(response.data as Map<String, dynamic>);
  }

  Exception _mapError(DioException e) => switch (e.response?.statusCode) {
        422 => Exception('Dữ liệu không hợp lệ'),
        _ => Exception(e.message ?? 'Lỗi không xác định'),
      };
}
