import 'package:flutter/foundation.dart';
import '../models/fall_event.dart';
import '../repositories/fall_event_repository.dart';

class FallEventProvider extends ChangeNotifier {
  final FallEventRepository _repository;

  List<FallEvent> _events = [];
  bool _isLoading = false;
  String? _error;

  List<FallEvent> get events => List.unmodifiable(_events);
  bool get isLoading => _isLoading;
  String? get error => _error;

  FallEventProvider(this._repository);

  Future<void> loadEvents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _events = await _repository.getFalls();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
