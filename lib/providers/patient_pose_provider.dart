import 'package:flutter/foundation.dart';
import '../models/patient_pose_record.dart';
import '../repositories/fall_event_repository.dart';

class PatientPoseProvider extends ChangeNotifier {
  final FallEventRepository _repository;

  List<PatientPoseRecord> _records = [];
  bool _isLoading = false;
  String? _error;

  List<PatientPoseRecord> get records => _records;
  bool get isLoading => _isLoading;
  String? get error => _error;

  PatientPoseProvider(this._repository);

  Future<void> loadRecords({
    int page = 1,
    int pageSize = 20,
    String? personId,
    String? dateFrom,
    String? dateTo,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _records = await _repository.getPatientPoses(
        page: page,
        pageSize: pageSize,
        personId: personId,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void addFromWs(PatientPoseRecord record) {
    _records = [record, ..._records];
    notifyListeners();
  }
}
