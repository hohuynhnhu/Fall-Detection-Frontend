import 'package:flutter/foundation.dart';
import '../models/threshold_config.dart';
import '../repositories/threshold_repository.dart';

class ThresholdProvider extends ChangeNotifier {
  final ThresholdRepository _repository;

  ThresholdConfig? _config;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isResetting = false;
  String? _error;

  ThresholdConfig? get config => _config;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isResetting => _isResetting;
  String? get error => _error;

  ThresholdProvider(this._repository);

  Future<void> loadConfig({String? cameraId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _config = await _repository.getThresholds(cameraId: cameraId);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveConfig(ThresholdConfig config, {String? cameraId}) async {
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      _config = await _repository.updateThresholds(config, cameraId: cameraId);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> resetThresholds({String? cameraId}) async {
    _isResetting = true;
    _error = null;
    notifyListeners();
    try {
      await _repository.resetThresholds(cameraId: cameraId);
      _config = await _repository.getThresholds(cameraId: cameraId);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isResetting = false;
      notifyListeners();
    }
  }
}
