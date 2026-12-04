
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:8000';

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get Firebase authentication token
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

  // Common POST request
  Future<Map<String, dynamic>> postRequest({
    required String endpoint,
    required Map<String, dynamic> body,
  }) async {
    try {
      final uri = Uri.parse('http://10.0.2.2:8000/analyze');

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
        throw Exception(
          'Invalid backend response: ${response.body}',
        );
      }

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        if (data is Map) {
          return Map<String, dynamic>.from(data);
        }

        throw Exception('Backend returned an invalid response format.');
      }

      final message = data is Map
          ? data['message'] ??
          data['detail'] ??
          data['error']
          : null;

      throw Exception(
        message?.toString() ??
            'Backend request failed. Status: ${response.statusCode}',
      );
    } on TimeoutException {
      throw Exception(
        'Request timed out. Please try again.',
      );
    } on http.ClientException catch (e) {
      throw Exception('Network connection error: $e');
    }
  }

  // Check backend connection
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

  // Single API for both image and video analysis
  Future<Map<String, dynamic>> analyzeMedia({
    required String petId,
    required String petName,
    required String species,
    required String mediaUrl,
    required String mediaType,
    required String fileName,
    required Map<String, dynamic> questionnaire,
  }) async {
    if (petId.trim().isEmpty) {
      throw Exception('Pet ID is missing.');
    }

    if (mediaUrl.trim().isEmpty) {
      throw Exception('Media URL is missing.');
    }

    if (mediaType != 'image' && mediaType != 'video') {
      throw Exception('Unsupported media type.');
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
      },
    );
  }
}
