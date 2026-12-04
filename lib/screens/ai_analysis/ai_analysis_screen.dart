
import 'dart:convert';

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
  State<AIAnalysisScreen> createState() => _AIAnalysisScreenState();
}

class _AIAnalysisScreenState extends State<AIAnalysisScreen> {
  bool isAnalyzing = true;
  String? errorMessage;
  Map<String, dynamic>? analysisResult;

  @override
  void initState() {
    super.initState();
    _analyzeMedia();
  }

  Future<void> _analyzeMedia() async {
    if (!mounted) return;

    setState(() {
      isAnalyzing = true;
      errorMessage = null;
      analysisResult = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception(
          'Please login first to analyze your pet media.',
        );
      }

      if (widget.mediaUrl.trim().isEmpty) {
        throw Exception('Media URL is missing.');
      }

      if (widget.mediaId.trim().isEmpty) {
        throw Exception('Media ID is missing.');
      }

      final mediaRef = FirebaseFirestore.instance
          .collection('aiMedia')
          .doc(widget.mediaId);

      // Update media status to processing
      await mediaRef.update({
        'analysisStatus': 'processing',
        'updatedAt': FieldValue.serverTimestamp(),
        'analysisError': FieldValue.delete(),
      });

      // Call AI Analysis Service
      final result = await AIAnalysisService.analyzeMedia(
        petId: widget.petId,
        mediaUrl: widget.mediaUrl,
        mediaType: widget.mediaType,
        fileName: widget.fileName,
        petName: widget.petName,
        species: widget.species,
        questionnaire: widget.questionnaire,
      );

      final Map<String, dynamic> finalResult =
      Map<String, dynamic>.from(result);

      // Select Firestore collection
      final collectionName = widget.mediaType == 'image'
          ? 'skinAnalyses'
          : 'behaviorAnalyses';

      // Save analysis report
      final reportRef = await FirebaseFirestore.instance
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

      // Update media status to completed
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
      try {
        await FirebaseFirestore.instance
            .collection('aiMedia')
            .doc(widget.mediaId)
            .update({
          'analysisStatus': 'failed',
          'analysisError': e.toString(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // Preserve original error.
      }

      if (!mounted) return;

      setState(() {
        isAnalyzing = false;
        errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.mediaType == 'image'
              ? 'Pet Skin Analysis'
              : 'Pet Behavior Analysis',
        ),
        backgroundColor: const Color(0xFF7656A5),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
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
    );
  }

  // Loading Screen
  Widget _buildLoading() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(
          color: Color(0xFF7656A5),
        ),
        const SizedBox(height: 24),
        const Text(
          'Analyzing your pet media...',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          "Please wait while we process ${widget.petName}'s media.",
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  // Error Screen
  Widget _buildError() {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 55,
          ),
          const SizedBox(height: 16),
          const Text(
            'Analysis Failed',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            errorMessage ?? 'Something went wrong.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: isAnalyzing ? null : _analyzeMedia,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7656A5),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // Analysis Result Screen
  Widget _buildResult() {
    final formattedResult =
    const JsonEncoder.withIndent('  ')
        .convert(analysisResult);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 60,
          ),
          const SizedBox(height: 12),
          const Text(
            'Analysis Completed!',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            "${widget.petName}'s analysis has been saved successfully.",
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          const Text(
            'Analysis Result',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.grey.shade300,
              ),
            ),
            child: SelectableText(
              formattedResult,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7656A5),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                vertical: 14,
              ),
            ),
            child: const Text('Back'),
          ),
          const SizedBox(height: 12),
          const Text(
            'AI results are preliminary guidance only '
                'and are not a veterinary diagnosis.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
