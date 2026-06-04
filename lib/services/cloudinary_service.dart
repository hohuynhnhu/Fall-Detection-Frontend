import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  final String cloudName;
  final String apiKey;
  final String apiSecret;

  const CloudinaryService({
    required this.cloudName,
    required this.apiKey,
    required this.apiSecret,
  });

  bool get isConfigured =>
      cloudName.isNotEmpty && apiKey.isNotEmpty && apiSecret.isNotEmpty;

  /// Upload ảnh lên Cloudinary (signed upload).
  /// Trả về secure_url của ảnh đã upload.
  Future<String> uploadImage(XFile file) async {
    if (!isConfigured) {
      throw Exception(
          'Cloudinary chưa được cấu hình. Vui lòng điền thông tin trong file .env');
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final signature = _sign(timestamp);

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['api_key'] = apiKey
      ..fields['timestamp'] = '$timestamp'
      ..fields['signature'] = signature
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode != 200) {
      final msg = (jsonDecode(body) as Map<String, dynamic>)['error']
              ?['message'] as String? ??
          'Upload thất bại (${streamed.statusCode})';
      throw Exception(msg);
    }

    return (jsonDecode(body) as Map<String, dynamic>)['secure_url'] as String;
  }

  String _sign(int timestamp) {
    final input = 'timestamp=$timestamp$apiSecret';
    return sha1.convert(utf8.encode(input)).toString();
  }
}
