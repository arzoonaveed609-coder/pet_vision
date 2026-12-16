import 'package:provider/provider.dart';
import 'package:pet_vision/providers/ai_analysis_provider.dart';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/ai_analysis_service.dart';

class AIAnalysisScreen extends StatefulWidget {
  final String petId;
  final String petName;
  final String species;
  final String mediaId;
  final String mediaUrl;
  final String fileName;
  final String mediaType;
  final Map<String, dynamic> questionnaire;

  const AIAnalysisScreen({
    super.key,
    required this.petId,
    required this.petName,
    required this.species,
    required this.mediaId,
    required this.mediaUrl,
    required this.fileName,
    required this.mediaType,
    required this.questionnaire,
  });

  @override
  State<AIAnalysisScreen> createState() =>
      _AIAnalysisScreenState();
}

class _AIAnalysisScreenState extends State<AIAnalysisScreen> {
  bool isAnalyzing = true;
  String? errorMessage;
  Map<String, dynamic>? analysisResult;

  static const Color purple = Color(0xFF7965B5);
  static const Color lavender = Color(0xFFF1EDFA);
  static const Color ink = Color(0xFF29243B);
  static const Color background = Color(0xFFFAF9FE);

  @override
  void initState() {
    super.initState();
    _analyzeMedia();
  }

  // ------------------------------------------
  // AI MEDIA ANALYSIS
  // ------------------------------------------

  Future<void> _analyzeMedia() async {
    if (!mounted) return;

    setState(() {
      isAnalyzing = true;
      errorMessage = null;
      analysisResult = null;
    });

    final firestore = FirebaseFirestore.instance;
    final user = FirebaseAuth.instance.currentUser;

    try {
      if (user == null) {
        throw Exception('Please login first.');
      }

      if (widget.mediaId.trim().isEmpty ||
          widget.petId.trim().isEmpty ||
          widget.mediaUrl.trim().isEmpty) {
        throw Exception(
          'Required pet or media information is missing.',
        );
      }

      if (widget.mediaType != 'image' &&
          widget.mediaType != 'video') {
        throw Exception('Unsupported media type.');
      }

      // Verify media document
      final mediaRef = firestore
          .collection('aiMedia')
          .doc(widget.mediaId);

      final mediaSnapshot = await mediaRef.get();

      if (!mediaSnapshot.exists) {
        throw Exception('Media record does not exist.');
      }

      final mediaData = mediaSnapshot.data();

      if (mediaData == null ||
          mediaData['ownerId'] != user.uid) {
        throw Exception(
          'You do not have permission to access this media.',
        );
      }

      // Verify pet and media relationship
      if (mediaData['petId'] != widget.petId) {
        throw Exception(
          'Media does not belong to the selected pet.',
        );
      }

      // Mark as processing
      await mediaRef.update({
        'analysisStatus': 'processing',
        'updatedAt': FieldValue.serverTimestamp(),
        'analysisError': FieldValue.delete(),
      });

      // Run existing AI backend analysis
      final result = await context.read<AIAnalysisProvider>().analyzeMedia(
        petId: widget.petId,
        mediaUrl: widget.mediaUrl,
        mediaType: widget.mediaType,
        fileName: widget.fileName,
        petName: widget.petName,
        species: widget.species,
        questionnaire: widget.questionnaire,
      );

      final finalResult = Map<String, dynamic>.from(result);

      // Select report collection
      final collectionName = widget.mediaType == 'image'
          ? 'skinAnalyses'
          : 'behaviorAnalyses';

      // Save report to Firestore
      final reportRef = await firestore
          .collection(collectionName)
          .add({
        'ownerId': user.uid,
        'petId': widget.petId,
        'petName': widget.petName,
        'species': widget.species,
        'mediaId': widget.mediaId,
        'mediaUrl': widget.mediaUrl,
        'mediaType': widget.mediaType,
        'fileName': widget.fileName,
        'questionnaire': widget.questionnaire,
        'result': finalResult,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Mark analysis completed
      await mediaRef.update({
        'analysisStatus': 'completed',
        'reportId': reportRef.id,
        'reportCollection': collectionName,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        analysisResult = finalResult;
        isAnalyzing = false;
      });
    } catch (e) {
      // Preserve original error
      try {
        if (user != null &&
            widget.mediaId.trim().isNotEmpty) {
          final mediaRef = firestore
              .collection('aiMedia')
              .doc(widget.mediaId);

          final snapshot = await mediaRef.get();

          if (snapshot.exists &&
              snapshot.data()?['ownerId'] == user.uid) {
            await mediaRef.update({
              'analysisStatus': 'failed',
              'analysisError': e.toString(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      } catch (_) {
        // Do not replace original error
      }

      if (!mounted) return;

      setState(() {
        isAnalyzing = false;
        errorMessage = e.toString();
      });
    }
  }

  // ------------------------------------------
  // EXTRACT PET MOOD
  // ------------------------------------------

  String _getPetMood() {
    final result = analysisResult ?? {};

    final explicitMood = result['mood'] ??
        result['overallMood'] ??
        result['emotion'] ??
        result['emotionalState'];

    if (explicitMood != null &&
        explicitMood.toString().trim().isNotEmpty) {
      return explicitMood.toString();
    }

    // Fallback using existing AI observations
    final summary =
    (result['summary'] ?? '').toString().toLowerCase();

    final behavior =
    (result['observedBehavior'] ??
        result['behavior'] ??
        result['behaviour'] ??
        '')
        .toString()
        .toLowerCase();

    final text = '$summary $behavior';

    if (text.contains('fearful') ||
        text.contains('scared') ||
        text.contains('afraid')) {
      return 'Fearful';
    }

    if (text.contains('aggressive')) {
      return 'Agitated';
    }

    if (text.contains('stress') ||
        text.contains('anxious')) {
      return 'Stressed';
    }

    if (text.contains('playful') ||
        text.contains('playing')) {
      return 'Playful';
    }

    if (text.contains('happy') ||
        text.contains('excited')) {
      return 'Happy';
    }

    if (text.contains('resting') ||
        text.contains('relax') ||
        text.contains('grooming') ||
        text.contains('calm')) {
      return 'Calm & Relaxed';
    }

    return 'Mood unclear';
  }

  // ------------------------------------------
  // EXTRACT PET BEHAVIOR
  // ------------------------------------------

  List<String> _getPetBehavior() {
    final result = analysisResult ?? {};

    final value = result['observedBehavior'] ??
        result['behavior'] ??
        result['behaviour'];

    if (value is List) {
      return value
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
    }

    if (value != null && value.toString().trim().isNotEmpty) {
      return [value.toString()];
    }

    final summary = result['summary'];

    if (summary != null && summary.toString().trim().isNotEmpty) {
      return [summary.toString()];
    }

    return ['No clear behavior observations available.'];
  }

  // ------------------------------------------
  // MAIN SCREEN
  // ------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: Text(
          widget.mediaType == 'image'
              ? 'Pet Skin Analysis'
              : 'Pet Behavior Analysis',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: purple,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: isAnalyzing
                ? _buildLoading()
                : errorMessage != null
                ? _buildError()
                : analysisResult != null
                ? _buildResult()
                : const Text(
              'No analysis result available.',
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------
  // LOADING SCREEN
  // ------------------------------------------

  Widget _buildLoading() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(
          color: purple,
          strokeWidth: 3,
        ),
        const SizedBox(height: 25),
        const Text(
          'Analyzing Your Pet...',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: ink,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          "Please wait while we analyze ${widget.petName}'s media.",
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  // ------------------------------------------
  // ERROR SCREEN
  // ------------------------------------------

  Widget _buildError() {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 60,
          ),
          const SizedBox(height: 18),
          const Text(
            'Analysis Failed',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: ink,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            errorMessage ?? 'Something went wrong.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: isAnalyzing ? null : _analyzeMedia,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: purple,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------
  // ANALYSIS RESULT SCREEN
  // ------------------------------------------

  Widget _buildResult() {
    final mood = _getPetMood();
    final behaviors = _getPetBehavior();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),

          const Center(
            child: Icon(
              Icons.check_circle,
              color: Color(0xFF43A579),
              size: 65,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Analysis Completed!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: ink,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            "${widget.petName}'s analysis has been saved successfully.",
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 28),

          Text(
            widget.petName,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: ink,
            ),
          ),

          Text(
            widget.species,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 20),

          // PET MOOD CARD
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: lavender,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.mood,
                      color: purple,
                      size: 25,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Pet Mood',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Text(
                  mood,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: purple,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // PET BEHAVIOR CARD
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFE9E4F2),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.pets,
                      color: purple,
                      size: 25,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Observed Behavior',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                ...behaviors.map(
                      (behavior) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: purple,
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            behavior,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.5,
                              color: ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          const Text(
            'AI-generated observations are not a veterinary diagnosis.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 22),

          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Back',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          const SizedBox(height: 15),
        ],
      ),
    );
  }
}
