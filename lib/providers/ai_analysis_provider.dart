import 'package:flutter/foundation.dart';
import 'package:pet_vision/services/ai_analysis_service.dart';

/// Holds AI request state; all requests continue through the existing ApiService
/// and the existing backend endpoints. No URL, port or payload is changed here.
class AIAnalysisProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _result;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic>? get result => _result;

  Future<Map<String, dynamic>> analyzeMedia({required String petId,
    required String mediaUrl, required String mediaType, required String fileName,
    required String petName, required String species,
    required Map<String, dynamic> questionnaire, String analysisType = 'behavior'}) async {
    _isLoading = true; _error = null; _result = null; notifyListeners();
    try {
      _result = await AIAnalysisService.analyzeMedia(petId: petId, mediaUrl: mediaUrl,
          mediaType: mediaType, fileName: fileName, petName: petName,
          species: species, questionnaire: questionnaire, analysisType: analysisType);
      return _result!;
    } catch (e) { _error = e.toString(); rethrow; }
    finally { _isLoading = false; notifyListeners(); }
  }

  Future<Map<String, dynamic>> generateFoodPlan({required String petId,
    required String petName, required String species, required String breed,
    required double age, required String ageUnit, required double weight,
    required String gender, required String activityLevel,
    required List<String> healthConditions, required String allergies,
    required String additionalNotes}) async {
    _isLoading = true; _error = null; _result = null; notifyListeners();
    try {
      _result = await AIAnalysisService.generateFoodPlan(petId: petId,
          petName: petName, species: species, breed: breed, age: age,
          ageUnit: ageUnit, weight: weight, gender: gender,
          activityLevel: activityLevel, healthConditions: healthConditions,
          allergies: allergies, additionalNotes: additionalNotes);
      return _result!;
    } catch (e) { _error = e.toString(); rethrow; }
    finally { _isLoading = false; notifyListeners(); }
  }
  void clear() { _error = null; _result = null; notifyListeners(); }
}
