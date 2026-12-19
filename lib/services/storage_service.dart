import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../core/config.dart';

/// Uploads files to Cloudinary (unsigned preset) and returns the file URL.
class StorageService {
  Future<String> upload(String path, PlatformFile file) async {
    final bytes = file.bytes;
    if (bytes == null) {
      throw Exception('File data is not available: ${file.name}');
    }
    final folder =
        path.contains('/') ? path.substring(0, path.lastIndexOf('/')) : '';
    final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/auto/upload');

    final req = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConfig.cloudinaryUploadPreset
      ..fields['folder'] = folder
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: file.name));

    final res = await http.Response.fromStream(await req.send());
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Upload failed (${res.statusCode}): ${res.body}');
    }
    return jsonDecode(res.body)['secure_url'] as String;
  }

  /// Cloudinary links are already full URLs, so nothing more to fetch.
  Future<String> downloadUrl(String urlOrPath) async => urlOrPath;
}
