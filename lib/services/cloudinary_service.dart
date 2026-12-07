import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class CloudinaryService {
  final http.Client _client;

  CloudinaryService({http.Client? client}) : _client = client ?? http.Client();

  /// Uploads an image (leaf photo or snapshot) directly to Cloudinary using the
  /// unsigned upload preset (`verdant_cam`) into the `greenhouse` folder.
  Future<String?> uploadImageBytes(
    Uint8List bytes, {
    String filename = 'leaf_scan.jpg',
  }) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/image/upload',
    );

    try {
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = AppConfig.cloudinaryUploadPreset
        ..fields['folder'] = AppConfig.cloudinaryFolder
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: filename,
          ),
        );

      final streamed =
          await request.send().timeout(const Duration(seconds: 20));
      final body = await streamed.stream.bytesToString();

      if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
        final data = jsonDecode(body) as Map<String, dynamic>;
        return data['secure_url']?.toString();
      }
    } catch (_) {
      // Caller handles offline/error state gracefully.
    }
    return null;
  }

  /// Downloads image bytes from a Cloudinary/ESP32-CAM HTTPS URL so Firebase AI
  /// Logic (Gemini Vision) can analyze the live snapshot directly on-device.
  Future<Uint8List?> fetchImageBytes(String imageUrl) async {
    try {
      final res = await _client
          .get(Uri.parse(imageUrl))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        return res.bodyBytes;
      }
    } catch (_) {}
    return null;
  }
}
