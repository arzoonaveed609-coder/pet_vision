
import 'api_service.dart';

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
    String analysisType = 'behavior',
  }) async {
    if (petId.trim().isEmpty) {
      throw Exception('Pet ID is missing.');
    }

    if (mediaUrl.trim().isEmpty) {
      throw Exception('Media URL is missing.');
    }

    if (petName.trim().isEmpty || species.trim().isEmpty) {
      throw Exception('Pet information is incomplete.');
    }

    if (!mediaUrl.startsWith('https://')) {
      throw Exception('Please provide a valid secure media URL.');
    }

    if (!['image', 'video'].contains(mediaType)) {
      throw Exception('Unsupported media type.');
    }

    if (!['behavior', 'disease'].contains(analysisType)) {
      throw Exception('Invalid analysis type.');
    }

    if (analysisType == 'disease' && mediaType != 'image') {
      throw Exception('Disease analysis requires an image.');
    }

    final extension = fileName.split('.').last.toLowerCase();

    final supportedExtensions = mediaType == 'image'
        ? ['jpg', 'jpeg', 'png', 'webp']
        : ['mp4', 'mov', 'webm'];

    if (!supportedExtensions.contains(extension)) {
      throw Exception('Unsupported file format.');
    }

    final response = await _apiService.analyzeMedia(
      petId: petId,
      petName: petName,
      species: species,
      mediaUrl: mediaUrl,
      mediaType: mediaType,
      fileName: fileName,
      questionnaire: questionnaire,
      analysisType: analysisType,
    );

    if (response['success'] != true) {
      throw Exception(
        response['message']?.toString() ??
            response['error']?.toString() ??
            'AI analysis failed.',
      );
    }

    final rawResult = response['result'];

    if (rawResult is! Map) {
      throw Exception('Invalid AI analysis report received.');
    }

    return Map<String, dynamic>.from(rawResult);
  }
}
