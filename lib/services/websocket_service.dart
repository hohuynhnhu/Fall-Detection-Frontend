import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../core/constants.dart';
import '../models/pose_event.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _reconnectTimer;
  Timer? _pingTimer;
  DateTime? _lastMessageAt;

  final _eventController = StreamController<PoseEvent>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  bool _isConnected = false;

  Stream<PoseEvent> get events => _eventController.stream;
  Stream<bool> get connectionState => _connectionController.stream;
  bool get isConnected => _isConnected;

  void connect() {
    _reconnectTimer?.cancel();
    _pingTimer?.cancel();
    try {
      _channel = WebSocketChannel.connect(Uri.parse(AppConstants.wsUrl));
      _subscription = _channel!.stream.listen(
        _onMessage,
        onDone: _onDone,
        onError: _onError,
        cancelOnError: false,
      );
      _setConnected(true);
      _startPing();
    } catch (_) {
      _setConnected(false);
      _scheduleReconnect();
    }
  }

  void _startPing() {
    _pingTimer?.cancel();
    // Gửi ping mỗi 25s; nếu không nhận gì trong 60s → reconnect
    _pingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      if (!_isConnected) return;

      // Nếu không có message nào trong 60s → kết nối đã chết âm thầm
      if (_lastMessageAt != null &&
          DateTime.now().difference(_lastMessageAt!).inSeconds > 60) {
        _onDone();
        return;
      }

      try {
        _channel?.sink.add(jsonEncode({'type': 'ping'}));
      } catch (_) {
        _onDone();
      }
    });
  }

  void _onMessage(dynamic raw) {
    _lastMessageAt = DateTime.now();
    try {
      final json = jsonDecode(raw as String) as Map<String, dynamic>;
      // Bỏ qua pong response từ server
      if (json['type'] == 'pong') return;
      _eventController.add(PoseEvent.fromJson(json));
    } catch (_) {}
  }

  void _onDone() {
    _pingTimer?.cancel();
    _setConnected(false);
    _scheduleReconnect();
  }

  void _onError(dynamic _) {
    _pingTimer?.cancel();
    _setConnected(false);
    _scheduleReconnect();
  }

  void _setConnected(bool value) {
    if (_isConnected == value) return;
    _isConnected = value;
    _connectionController.add(value);
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), connect);
  }

  void disconnect() {
    _pingTimer?.cancel();
    _reconnectTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
    _setConnected(false);
  }

  void dispose() {
    disconnect();
    _eventController.close();
    _connectionController.close();
  }
}
