class AppConstants {
  static const String baseUrl = 'http://192.168.1.9:8000';
  static const String wsUrl = 'ws://192.168.1.9:8000/ws/live';

  static String imageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '$baseUrl$path';     
  }
}
