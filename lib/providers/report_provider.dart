import 'package:flutter/foundation.dart';
import '../models/report.dart';
import '../repositories/report_repository.dart';

class ReportProvider extends ChangeNotifier {
  final ReportRepository _repository;

  List<Report> _reports = [];
  bool _isLoading = false;
  String? _error;
  int _total = 0;
  int _page = 1;
  int _totalPages = 1;
  String? _statusFilter;

  List<Report> get reports => List.unmodifiable(_reports);
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get total => _total;
  bool get hasMore => _page < _totalPages;

  ReportProvider(this._repository);

  Future<void> loadReports({String? status, bool reset = false}) async {
    if (reset || status != _statusFilter) {
      _statusFilter = status;
      _page = 1;
      _reports = [];
    }
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _repository.getReports(
        status: _statusFilter,
        page: _page,
      );
      _reports = [..._reports, ...result.items];
      _total = result.total;
      _totalPages = result.totalPages;
    } catch (e) {
      _error = _clean(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoading || !hasMore) return;
    _page++;
    await loadReports();
  }

  Future<String?> submitReport({
    required String category,
    required String title,
    required String description,
  }) async {
    try {
      final report = await _repository.createReport(
        category: category,
        title: title,
        description: description,
      );
      if (_statusFilter == null || _statusFilter == 'pending') {
        _reports = [report, ..._reports];
        _total++;
        notifyListeners();
      }
      return null;
    } catch (e) {
      return _clean(e);
    }
  }

  String _clean(Object e) => e.toString().replaceFirst('Exception: ', '');
}
