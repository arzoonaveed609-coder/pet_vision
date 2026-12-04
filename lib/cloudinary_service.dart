
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:http/http.dart' as http;

class CloudinaryService {
  static const String cloudName = 'hguooeym';
  static const String uploadPreset = 'pet_visioion_unsigned';

  // Upload image using bytes
  static Future<String> uploadImage(
      Uint8List bytes,
      String fileName,
      ) {
    return _uploadMedia(
      bytes: bytes,
      fileName: fileName,
      resourceType: 'image',
    );
  }

  // Upload video using bytes
  static Future<String> uploadVideo(
      Uint8List bytes,
      String fileName,
      ) {
    return _uploadMedia(
      bytes: bytes,
      fileName: fileName,
      resourceType: 'video',
    );
  }

  // Upload image/video using bytes
  static Future<String> _uploadMedia({
    required Uint8List bytes,
    required String fileName,
    required String resourceType,
  }) async {
    final url = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload',
    );

    final request = http.MultipartRequest('POST', url);

    request.fields['upload_preset'] = uploadPreset;
    request.fields['folder'] = 'petvision';

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: fileName,
      ),
    );

    final response = await request.send();
    final body = await response.stream.bytesToString();

    final Map<String, dynamic> data = jsonDecode(body);

    if (response.statusCode >= 200 &&
        response.statusCode < 300) {
      final secureUrl = data['secure_url']?.toString();

      if (secureUrl != null && secureUrl.isNotEmpty) {
        return secureUrl;
      }

      throw Exception('Cloudinary did not return a secure URL.');
    }

    throw Exception(
      data['error']?['message'] ?? 'Cloudinary upload failed.',
    );
  }

  // Upload image/video using file path
  static Future<String> uploadFileFromPath({
    required String filePath,
    required String fileName,
    required String mediaType,
  }) async {
    if (mediaType != 'image' && mediaType != 'video') {
      throw Exception('Unsupported media type.');
    }

    final file = File(filePath);

    if (!await file.exists()) {
      throw Exception('Selected media file not found.');
    }

    final endpoint =
        'https://api.cloudinary.com/v1_1/$cloudName/$mediaType/upload';

    final request = http.MultipartRequest(
      'POST',
      Uri.parse(endpoint),
    );

    request.fields['upload_preset'] = uploadPreset;
    request.fields['folder'] = 'petvision';

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        file.path,
        filename: fileName,
      ),
    );

    final streamedResponse = await request.send();

    final response = await http.Response.fromStream(
      streamedResponse,
    );

    final Map<String, dynamic> data = jsonDecode(response.body);

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        data['error']?['message'] ?? 'Cloudinary upload failed.',
      );
    }

    final secureUrl = data['secure_url']?.toString();

    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Cloudinary did not return a secure URL.');
    }

    return secureUrl;
  }
}
