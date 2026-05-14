import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/pose_event.dart';
import '../models/pose_state.dart';
import '../repositories/fall_event_repository.dart';
import '../services/websocket_service.dart';

class LiveStatusProvider extends ChangeNotifier {
  final WebSocketService _ws;
  final FallEventRepository _repository;

  final _fallAlertController = StreamController<PoseEvent>.broadcast();
  final _personDetectedController = StreamController<PoseEvent>.broadcast();
  StreamSubscription? _wsSub;
  StreamSubscription? _connSub;

  final Map<String, PoseState> _cameraStates = {};
  bool _isConnected = false;
  bool _isLoading = false;
  String? _error;

  Stream<PoseEvent> get fallAlertStream => _fallAlertController.stream;
  Stream<PoseEvent> get personDetectedStream => _personDetectedController.stream;
  List<PoseState> get cameraStates => _cameraStates.values.toList();
  bool get isConnected => _isConnected;
  bool get isLoading => _isLoading;
  String? get error => _error;

  LiveStatusProvider(this._ws, this._repository);

  Future<void> initialize() async {
    _connSub = _ws.connectionState.listen((connected) {
      _isConnected = connected;
      notifyListeners();
    });
    _wsSub = _ws.events.listen(_handleWsEvent);
    _ws.connect();
    await loadLiveStates();
  }

  Future<void> loadLiveStates() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final states = await _repository.getLiveStates();
      _cameraStates
        ..clear()
        ..addEntries(states.map((s) => MapEntry(s.cameraId, s)));
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _handleWsEvent(PoseEvent event) {
    switch (event.type) {
      case 'fall_alert':
        _fallAlertController.add(event);
        _updateCameraState(event);
      case 'state_update':
        _updateCameraState(event);
      case 'snapshot':
        _updateSnapshot(event);
      case 'person_detected':
        _personDetectedController.add(event);
    }
  }

  void _updateCameraState(PoseEvent event) {
    final existing = _cameraStates[event.cameraId];
    _cameraStates[event.cameraId] = PoseState(
      cameraId: event.cameraId,
      cameraName: existing?.cameraName,
      state: event.state ?? existing?.state ?? 'normal',
      lastUpdate: event.timestamp,
      snapshotUrl: event.snapshotUrl ?? existing?.snapshotUrl,
    );
    notifyListeners();
  }

  void _updateSnapshot(PoseEvent event) {
    final existing = _cameraStates[event.cameraId];
    if (existing != null) {
      _cameraStates[event.cameraId] = existing.copyWith(
        snapshotUrl: event.snapshotUrl,
        lastUpdate: event.timestamp,
      );
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _connSub?.cancel();
    _ws.dispose();
    _fallAlertController.close();
    _personDetectedController.close();
    super.dispose();
  }
}
