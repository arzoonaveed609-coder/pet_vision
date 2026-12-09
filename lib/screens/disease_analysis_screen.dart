
import 'dart:io';
import 'package:pet_vision/services/ai_analysis_service.dart';
import 'package:pet_vision/cloudinary_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';



class DiseaseAnalysisScreen extends StatefulWidget {
  const DiseaseAnalysisScreen({super.key});

  @override
  State<DiseaseAnalysisScreen> createState() =>
      _DiseaseAnalysisScreenState();
}

class _DiseaseAnalysisScreenState
    extends State<DiseaseAnalysisScreen> {
  final ImagePicker _picker = ImagePicker();

  String? selectedPetId;
  String? selectedPetName;
  String? selectedSpecies;

  File? selectedImage;
  String? uploadedImageUrl;
  String? selectedFileName;

  bool isUploading = false;
  bool isAnalyzing = false;

  Map<String, dynamic>? report;
  String? errorMessage;

  static const Color purple = Color(0xFF7652C8);
  static const Color lavender = Color(0xFFF0EBFA);
  static const Color ink = Color(0xFF29243A);
  static const Color background = Color(0xFFFAF9FE);

  bool get isBusy => isUploading || isAnalyzing;

  // Select image from gallery or camera.
  Future<void> _pickImage(ImageSource source) async {
    if (isBusy) return;

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (image == null || !mounted) return;

      setState(() {
        selectedImage = File(image.path);
        selectedFileName = image.name;
        uploadedImageUrl = null;
        report = null;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      _showMessage('Unable to select image: $e');
    }
  }

  // Upload image to Cloudinary and analyze through AIAnalysisService.
  Future<void> _uploadAndAnalyze() async {
    if (isBusy) return;

    if (selectedPetId == null ||
        selectedPetName == null ||
        selectedSpecies == null) {
      _showMessage('Please select a pet first.');
      return;
    }

    if (selectedImage == null || selectedFileName == null) {
      _showMessage('Please select a skin image first.');
      return;
    }

    setState(() {
      isUploading = true;
      isAnalyzing = false;
      report = null;
      errorMessage = null;
      uploadedImageUrl = null;
    });

    try {
      // Step 1: Upload image to existing Cloudinary service.
      final mediaUrl = await CloudinaryService.uploadFileFromPath(
        filePath: selectedImage!.path,
        fileName: selectedFileName!,
        mediaType: 'image',
      );

      if (mediaUrl.isEmpty) {
        throw Exception('Image upload failed.');
      }

      if (!mounted) return;

      setState(() {
        uploadedImageUrl = mediaUrl;
        isUploading = false;
        isAnalyzing = true;
      });

      // Step 2: Analyze image using AIAnalysisService.
      // ApiService is handled internally by AIAnalysisService.
      final result = await AIAnalysisService.analyzeMedia(
        petId: selectedPetId!,
        petName: selectedPetName!,
        species: selectedSpecies!,
        mediaUrl: mediaUrl,
        mediaType: 'image',
        fileName: selectedFileName!,
        questionnaire: {},
        analysisType: 'disease',
      );

      if (!mounted) return;

      // Step 3: result is already the report Map.
      setState(() {
        report = result;
        isAnalyzing = false;
        isUploading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isUploading = false;
        isAnalyzing = false;
        errorMessage = e
            .toString()
            .replaceFirst('Exception: ', '');
      });
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: purple,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Convert report values into a readable list.
  List<String> _listValue(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }

    if (value is String && value.trim().isNotEmpty) {
      return [value];
    }

    return [];
  }

  // Reusable report section.
  Widget _section(
      String title,
      IconData icon,
      dynamic value,
      ) {
    final items = _listValue(value);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: lavender),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: purple, size: 21),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const Text(
              'No additional information available.',
              style: TextStyle(color: Colors.black54),
            )
          else
            ...items.map(
                  (item) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.circle,
                      size: 7,
                      color: purple,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(
                          color: ink,
                          height: 1.45,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // AI report display.
  Widget _reportCard() {
    if (report == null) {
      return const SizedBox.shrink();
    }

    final urgency =
        report!['urgency']?.toString() ?? 'Unclear';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),

        const Text(
          'AI Analysis Report',
          style: TextStyle(
            color: ink,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 14),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF7652C8),
                Color(0xFF9A7BE0),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Possible Skin Observation',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                report!['skinCondition']?.toString() ??
                    'Unclear',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 14),

              Text(
                report!['summary']?.toString() ??
                    'No summary available.',
                style: const TextStyle(
                  color: Colors.white,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: lavender,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.warning_amber,
                color: purple,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Urgency: $urgency',
                  style: const TextStyle(
                    color: ink,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        _section(
          'Visible Signs',
          Icons.visibility_outlined,
          report!['visibleSigns'],
        ),

        _section(
          'Possible Conditions',
          Icons.health_and_safety_outlined,
          report!['possibleConditions'],
        ),

        _section(
          'Possible Causes',
          Icons.info_outline,
          report!['possibleCauses'],
        ),

        _section(
          'Care Guidance',
          Icons.favorite_outline,
          report!['careGuidance'],
        ),

        _section(
          'What to Avoid',
          Icons.block_outlined,
          report!['avoid'],
        ),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: lavender,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Veterinary Advice',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                report!['vetVisit']?.toString() ??
                    'Consult a veterinarian.',
                style: const TextStyle(
                  color: ink,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        _section(
          'Analysis Limitations',
          Icons.info_outline,
          report!['limitations'],
        ),

        const Text(
          'Important: This AI report provides only preliminary '
              'visual observations. It cannot confirm a disease or '
              'replace a veterinary examination.',
          style: TextStyle(
            color: Colors.black54,
            fontSize: 12,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // Main screen.
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please login first.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'AI Disease Analysis',
          style: TextStyle(
            color: ink,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: background,
        elevation: 0,
        iconTheme: const IconThemeData(color: ink),
      ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('pets')
            .where('ownerId', isEqualTo: user.uid)
            .snapshots(),

        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load pets.'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: purple,
              ),
            );
          }

          final pets = snapshot.data!.docs;

          if (pets.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No pets found. Please add a pet profile first.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          // If the selected pet is deleted, clear its selection.
          if (selectedPetId != null &&
              !pets.any((pet) => pet.id == selectedPetId)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;

              setState(() {
                selectedPetId = null;
                selectedPetName = null;
                selectedSpecies = null;
                report = null;
                selectedImage = null;
                selectedFileName = null;
                uploadedImageUrl = null;
              });
            });
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Intro card.
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    color: lavender,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.health_and_safety,
                        color: purple,
                        size: 34,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Pet Skin Health Check',
                        style: TextStyle(
                          color: ink,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Upload a clear picture of your pet’s skin '
                            'to receive preliminary AI observations.',
                        style: TextStyle(
                          color: Colors.black54,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Select Your Pet',
                  style: TextStyle(
                    color: ink,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 10),

                DropdownButtonFormField<String>(
                  value: pets.any((pet) => pet.id == selectedPetId)
                      ? selectedPetId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    hintText: 'Choose a pet',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: pets.map((pet) {
                    final data = pet.data();

                    return DropdownMenuItem<String>(
                      value: pet.id,
                      child: Text(
                        data['name']?.toString() ?? 'Unnamed Pet',
                      ),
                    );
                  }).toList(),
                  onChanged: isBusy
                      ? null
                      : (value) {
                    if (value == null) return;

                    final pet = pets.firstWhere(
                          (item) => item.id == value,
                    );

                    final data = pet.data();

                    setState(() {
                      selectedPetId = pet.id;
                      selectedPetName =
                          data['name']?.toString() ?? 'Pet';
                      selectedSpecies =
                          data['type']?.toString() ?? 'Unknown';

                      report = null;
                      errorMessage = null;
                      selectedImage = null;
                      selectedFileName = null;
                      uploadedImageUrl = null;
                    });
                  },
                ),

                const SizedBox(height: 24),

                const Text(
                  'Upload Skin Image',
                  style: TextStyle(
                    color: ink,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 10),

                GestureDetector(
                  onTap: isBusy
                      ? null
                      : () => _pickImage(ImageSource.gallery),
                  child: Container(
                    width: double.infinity,
                    height: 210,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: purple.withOpacity(0.35),
                        width: 1.5,
                      ),
                    ),
                    child: selectedImage == null
                        ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          color: purple,
                          size: 48,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Tap to select an image',
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'JPG, PNG or WEBP',
                          style: TextStyle(
                            color: Colors.black45,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    )
                        : ClipRRect(
                      borderRadius: BorderRadius.circular(17),
                      child: Image.file(
                        selectedImage!,
                        width: double.infinity,
                        height: 210,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Center(
                            child: Text('Unable to display image.'),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                if (selectedFileName != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    selectedFileName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isBusy
                            ? null
                            : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(
                          Icons.photo_library_outlined,
                        ),
                        label: const Text('Gallery'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: purple,
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isBusy
                            ? null
                            : () => _pickImage(ImageSource.camera),
                        icon: const Icon(
                          Icons.camera_alt_outlined,
                        ),
                        label: const Text('Camera'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: purple,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: isBusy ? null : _uploadAndAnalyze,
                    icon: const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                    ),
                    label: Text(
                      isUploading
                          ? 'Uploading Image...'
                          : isAnalyzing
                          ? 'Analyzing Image...'
                          : 'Analyze Skin Image',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purple,
                      disabledBackgroundColor: purple.withOpacity(0.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                ),

                if (isBusy) ...[
                  const SizedBox(height: 18),
                  const Center(
                    child: CircularProgressIndicator(
                      color: purple,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      isUploading
                          ? 'Uploading image securely...'
                          : 'AI is examining the image...',
                      style: const TextStyle(
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ],

                if (errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Colors.red.shade800,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            errorMessage!,
                            style: TextStyle(
                              color: Colors.red.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                _reportCard(),

                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }
}
