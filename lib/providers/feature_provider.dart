import 'package:flutter/foundation.dart';
import '../models/feature_config.dart';
import '../repositories/feature_repository.dart';

class FeatureProvider extends ChangeNotifier {
  final FeatureRepository _repository;

  FeatureConfig? _config;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;

  FeatureConfig? get config => _config;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  FeatureProvider(this._repository);

  Future<void> loadConfig({String? cameraId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _config = await _repository.getFeatures(cameraId: cameraId);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveConfig(FeatureConfig config, {String? cameraId}) async {
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      _config = await _repository.updateFeatures(config, cameraId: cameraId);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
