class AppException implements Exception {
  final String message;
  const AppException(this.message);
  @override
  String toString() => message;
}

class ApiException extends AppException {
  final int? statusCode;
  const ApiException({required String message, this.statusCode})
      : super(message);
}

class WebSocketException extends AppException {
  const WebSocketException(super.message);
}
