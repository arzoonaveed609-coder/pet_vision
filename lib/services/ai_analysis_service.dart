
import 'api_service.dart';

class AIAnalysisService {
  static final ApiService _apiService = ApiService();

  // ==========================================
  // AI FOOD RECOMMENDATION
  // ==========================================

  static Future<Map<String, dynamic>> generateFoodPlan({
    required String petId,
    required String petName,
    required String species,
    required String breed,
    required double age,
    required String ageUnit,
    required double weight,
    required String gender,
    required String activityLevel,
    required List<String> healthConditions,
    required String allergies,
    required String additionalNotes,
  }) async {
    if (petId.trim().isEmpty || petName.trim().isEmpty) {
      throw Exception('Pet information is missing.');
    }

    if (species.trim().isEmpty ||
        breed.trim().isEmpty ||
        age <= 0 ||
        weight <= 0) {
      throw Exception('Please provide valid pet details.');
    }

    final response = await _apiService.postRequest(
      endpoint: '/api/ai/food-recommendation',
      body: {
        'petId': petId,
        'petName': petName,
        'species': species,
        'breed': breed,
        'age': age,
        'ageUnit': ageUnit,
        'weight': weight,
        'gender': gender,
        'activityLevel': activityLevel,
        'healthConditions': healthConditions,
        'allergies': allergies,
        'additionalNotes': additionalNotes,
      },
    );

    if (response['success'] != true) {
      throw Exception(
        response['message']?.toString() ??
            response['error']?.toString() ??
            'Food recommendation failed.',
      );
    }

    final result = response['result'];

    if (result is! Map) {
      throw Exception('Invalid food recommendation received.');
    }

    return Map<String, dynamic>.from(result);
  }

  // ==========================================
  // AI PET BEHAVIOUR & DISEASE ANALYSIS
  // ==========================================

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
