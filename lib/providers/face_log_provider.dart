import 'package:flutter/foundation.dart';
import '../models/face_log.dart';
import '../repositories/face_log_repository.dart';

class FaceLogProvider extends ChangeNotifier {
  final FaceLogRepository _repository;

  List<FaceLog> _logs       = [];
  FaceLogSummary? _summary;
  bool _isLoading           = false;
  bool _isLoadingMore       = false;
  bool _hasMore             = true;
  int  _currentPage         = 1;
  String? _error;

  static const int _pageSize = 20;

  List<FaceLog>    get logs       => List.unmodifiable(_logs);
  FaceLogSummary?  get summary    => _summary;
  bool             get isLoading  => _isLoading;
  bool             get isLoadingMore => _isLoadingMore;
  bool             get hasMore    => _hasMore;
  String?          get error      => _error;

  FaceLogProvider(this._repository);

  Future<void> loadSummary() async {
    try {
      _summary = await _repository.getSummary();
      notifyListeners();
    } catch (_) {
      // summary is non-critical — don't surface error
    }
  }

  Future<void> loadLogs() async {
    _isLoading  = true;
    _error      = null;
    _currentPage = 1;
    notifyListeners();
    try {
      final result = await _repository.getLogs(page: 1, limit: _pageSize);
      _logs    = result.items;
      _hasMore = _currentPage < result.totalPages;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    _isLoadingMore = true;
    notifyListeners();
    try {
      final nextPage = _currentPage + 1;
      final result   = await _repository.getLogs(page: nextPage, limit: _pageSize);
      _logs.addAll(result.items);
      _currentPage = nextPage;
      _hasMore     = _currentPage < result.totalPages;
    } catch (_) {
      // silent — user can pull-to-refresh
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    await Future.wait([loadSummary(), loadLogs()]);
  }
}
