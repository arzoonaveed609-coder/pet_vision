
import '../servicess/api_service.dart';

class AIAnalysisService {
  static final ApiService _apiService = ApiService();

  static Future<Map<String, dynamic>> analyzeMedia({
    required String petId,
    required String mediaUrl,
    required String mediaType,
    required String fileName,
    required String petName,
    required String species,
    required Map<String, dynamic> questionnaire,
  }) async {
    // Validate pet ID
    if (petId.trim().isEmpty) {
      throw Exception('Pet ID is missing.');
    }

    // Validate media URL
    if (mediaUrl.trim().isEmpty) {
      throw Exception('Media URL is missing.');
    }

    if (!mediaUrl.startsWith('https://')) {
      throw Exception(
        'Valid HTTPS Cloudinary URL required.',
      );
    }

    // Validate media type
    if (mediaType != 'image' && mediaType != 'video') {
      throw Exception('Unsupported media type.');
    }

    // Validate file name
    if (fileName.trim().isEmpty || !fileName.contains('.')) {
      throw Exception('Invalid media file name.');
    }

    // Validate image and video extensions
    final extension = fileName.split('.').last.toLowerCase();

    const supportedImages = {
      'jpg',
      'jpeg',
      'png',
      'webp',
    };

    const supportedVideos = {
      'mp4',
      'mov',
      'webm',
    };

    if (mediaType == 'image' &&
        !supportedImages.contains(extension)) {
      throw Exception('Unsupported image format.');
    }

    if (mediaType == 'video' &&
        !supportedVideos.contains(extension)) {
      throw Exception('Unsupported video format.');
    }

    try {
      // Send both image and video to the same backend API
      final response = await _apiService.analyzeMedia(
        petId: petId,
        petName: petName,
        species: species,
        mediaUrl: mediaUrl,
        mediaType: mediaType,
        fileName: fileName,
        questionnaire: questionnaire,
      );

      // Extract analysis result
      final rawResult = response['result'];

      if (rawResult is Map) {
        return Map<String, dynamic>.from(rawResult);
      }

      throw Exception(
        'Backend response does not contain a valid result object.',
      );
    } catch (e) {
      throw Exception(
        'Pet analysis failed: ${e.toString()}',
      );
    }
  }
}
