import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../core/exceptions.dart';

class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<dynamic> get(String path) async {
    final response = await _client.get(
      Uri.parse('${AppConstants.baseUrl}$path'),
      headers: {'Accept': 'application/json'},
    );
    return _parse(response);
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    final response = await _client.put(
      Uri.parse('${AppConstants.baseUrl}$path'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode(body),
    );
    return _parse(response);
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final response = await _client.post(
      Uri.parse('${AppConstants.baseUrl}$path'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode(body),
    );
    return _parse(response);
  }

  Future<dynamic> patch(String path, Map<String, dynamic> body) async {
    final response = await _client.patch(
      Uri.parse('${AppConstants.baseUrl}$path'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode(body),
    );
    return _parse(response);
  }

  Future<dynamic> delete(String path) async {
    final response = await _client.delete(
      Uri.parse('${AppConstants.baseUrl}$path'),
      headers: {'Accept': 'application/json'},
    );
    return _parse(response);
  }

  dynamic _parse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }
    throw ApiException(
        message: response.body, statusCode: response.statusCode);
  }
}
