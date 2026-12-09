
import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:8000';

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<Map<String, String>> _getHeaders() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Firebase authentication token is missing.');
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> postRequest({
    required String endpoint,
    required Map<String, dynamic> body,
  }) async {
    try {
      final normalizedEndpoint =
      endpoint.startsWith('/') ? endpoint : '/$endpoint';

      final uri = Uri.parse('$baseUrl$normalizedEndpoint');

      final response = await http
          .post(
        uri,
        headers: await _getHeaders(),
        body: jsonEncode(body),
      )
          .timeout(const Duration(minutes: 3));

      dynamic data;

      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = null;
      }

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        if (data is Map) {
          return Map<String, dynamic>.from(data);
        }

        throw Exception('Backend returned an invalid response format.');
      }

      String message =
          'Backend request failed. Status: ${response.statusCode}';

      if (data is Map) {
        message = (
            data['message'] ??
                data['detail'] ??
                data['error'] ??
                message
        ).toString();
      } else if (response.statusCode == 503) {
        message = 'AI service is temporarily unavailable.';
      } else if (response.body.isNotEmpty) {
        message = response.body;
      }

      throw Exception(message);
    } on TimeoutException {
      throw Exception('Request timed out. Please try again.');
    } on http.ClientException catch (e) {
      throw Exception('Network connection error: $e');
    }
  }

  Future<bool> checkBackend() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/'))
          .timeout(const Duration(seconds: 10));

      return response.statusCode >= 200 &&
          response.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> analyzeMedia({
    required String petId,
    required String petName,
    required String species,
    required String mediaUrl,
    required String mediaType,
    required String fileName,
    required Map<String, dynamic> questionnaire,
    String analysisType = 'behavior',
  }) async {
    if (_auth.currentUser == null) {
      throw Exception('Please login first.');
    }

    if (petId.trim().isEmpty) {
      throw Exception('Pet ID is missing.');
    }

    if (mediaUrl.trim().isEmpty) {
      throw Exception('Media URL is missing.');
    }

    if (petName.trim().isEmpty || species.trim().isEmpty) {
      throw Exception('Pet information is incomplete.');
    }

    if (!['behavior', 'disease'].contains(analysisType)) {
      throw Exception('Invalid analysis type.');
    }

    if (!['image', 'video'].contains(mediaType)) {
      throw Exception('Invalid media type.');
    }

    if (analysisType == 'disease' && mediaType != 'image') {
      throw Exception('Disease analysis requires an image.');
    }

    return postRequest(
      endpoint: '/api/ai/analyze',
      body: {
        'petId': petId,
        'petName': petName,
        'species': species,
        'mediaUrl': mediaUrl,
        'mediaType': mediaType,
        'fileName': fileName,
        'questionnaire': questionnaire,
        'analysisType': analysisType,
      },
    );
  }
}
