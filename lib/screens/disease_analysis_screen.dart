import 'package:provider/provider.dart';
import 'package:pet_vision/providers/ai_analysis_provider.dart';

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

  // Questionnaire controllers
  final TextEditingController _problemController =
  TextEditingController();

  final TextEditingController _durationController =
  TextEditingController();

  String _diseaseCategory = 'Skin Issue';
  String? _problemTrend;
  bool? _isUnderTreatment;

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
  bool reportSaved = false;
  bool isSavingReport = false;

  static const Color purple = Color(0xFF7652C8);
  static const Color lavender = Color(0xFFF0EBFA);
  static const Color ink = Color(0xFF29243A);
  static const Color background = Color(0xFFFAF9FE);

  bool get isBusy => isUploading || isAnalyzing;

  @override
  void dispose() {
    _problemController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  // Select image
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

  // Upload and analyze
  Future<void> _uploadAndAnalyze() async {
    if (isBusy) return;

    if (selectedPetId == null ||
        selectedPetName == null ||
        selectedSpecies == null) {
      _showMessage('Please select a pet first.');
      return;
    }

    if (selectedImage == null || selectedFileName == null) {
      _showMessage('Please select a pet image first.');
      return;
    }

    // Questionnaire validation
    if (_problemController.text.trim().isEmpty ||
        _durationController.text.trim().isEmpty ||
        _problemTrend == null ||
        _isUnderTreatment == null) {
      _showMessage(
        'Please answer all health questionnaire questions.',
      );
      return;
    }

    setState(() {
      isUploading = true;
      isAnalyzing = false;
      report = null;
      reportSaved = false;
      errorMessage = null;
      uploadedImageUrl = null;
    });

    try {
      // Step 1: Upload image to existing Cloudinary service
      final mediaUrl =
      await CloudinaryService.uploadFileFromPath(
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

      // Step 2: Send image URL and questionnaire to AI
      final result = await context.read<AIAnalysisProvider>().analyzeMedia(
        petId: selectedPetId!,
        petName: selectedPetName!,
        species: selectedSpecies!,
        mediaUrl: mediaUrl,
        mediaType: 'image',
        fileName: selectedFileName!,
        questionnaire: {
          'diseaseCategory': _diseaseCategory,
          'reportedProblem': _problemController.text.trim(),
          'problemDuration': _durationController.text.trim(),
          'problemTrend': _problemTrend,
          'currentlyUnderTreatment': _isUnderTreatment,
        },
        analysisType: 'disease',
      );

      if (!mounted) return;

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
        errorMessage = e.toString().replaceFirst(
          'Exception: ',
          '',
        );
      });
    }
  }

  Future<void> _saveReport() async {
    if (report == null || isSavingReport || reportSaved) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || selectedPetId == null) {
      _showMessage('Please login and select a pet first.');
      return;
    }
    setState(() => isSavingReport = true);
    try {
      await FirebaseFirestore.instance.collection('diseaseAnalyses').add({
        'ownerId': user.uid,
        'petId': selectedPetId,
        'petName': selectedPetName,
        'species': selectedSpecies,
        'mediaUrl': uploadedImageUrl,
        'fileName': selectedFileName,
        'mediaType': 'image',
        'questionnaire': {
          'diseaseCategory': _diseaseCategory,
          'reportedProblem': _problemController.text.trim(),
          'problemDuration': _durationController.text.trim(),
          'problemTrend': _problemTrend,
          'currentlyUnderTreatment': _isUnderTreatment,
        },
        'result': report,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      setState(() => reportSaved = true);
      _showMessage('Disease analysis report saved.');
    } catch (e) {
      if (mounted) _showMessage('Could not save report: $e');
    } finally {
      if (mounted) setState(() => isSavingReport = false);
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

  // Questionnaire title
  Widget _questionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: ink,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // Questionnaire text field decoration
  InputDecoration _questionDecoration(
      String hint,
      IconData icon,
      ) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13,
        color: Colors.black38,
      ),
      prefixIcon: Icon(icon, color: purple, size: 20),
      filled: true,
      fillColor: background,
      contentPadding: const EdgeInsets.all(15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: lavender),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: lavender),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: purple,
          width: 1.5,
        ),
      ),
    );
  }

  // Choice option
  Widget _choiceOption(
      String title,
      IconData icon,
      bool selected,
      VoidCallback onTap, {
        bool compact = false,
      }) {
    return InkWell(
      onTap: isBusy ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 13,
          vertical: 13,
        ),
        margin: EdgeInsets.only(
          bottom: compact ? 0 : 8,
        ),
        decoration: BoxDecoration(
          color: selected ? lavender : background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? purple : lavender,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: compact
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            Icon(icon, size: 19, color: purple),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                title,
                style: const TextStyle(
                  color: ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Complete health questionnaire
  Widget _buildQuestionnaire() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: lavender),
        boxShadow: [
          BoxShadow(
            color: purple.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.health_and_safety_outlined,
                color: purple,
                size: 23,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Pet Health Questionnaire',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: ink,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          const Text(
            'Please answer these questions to help AI '
                'understand your pet’s condition.',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 13,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 22),

          _questionTitle(
            '1. What problem have you noticed in your pet?',
          ),

          TextField(
            controller: _problemController,
            maxLines: 3,
            enabled: !isBusy,
            textCapitalization: TextCapitalization.sentences,
            decoration: _questionDecoration(
              'Describe your pet’s problem...',
              Icons.edit_note,
            ),
          ),

          const SizedBox(height: 20),

          _questionTitle(
            '2. How long has your pet had this problem?',
          ),

          TextField(
            controller: _durationController,
            enabled: !isBusy,
            textCapitalization: TextCapitalization.sentences,
            decoration: _questionDecoration(
              'e.g. 3 days, 2 weeks, 1 month',
              Icons.calendar_today_outlined,
            ),
          ),

          const SizedBox(height: 20),

          _questionTitle(
            '3. How is the problem changing?',
          ),

          const SizedBox(height: 10),

          _choiceOption(
            'Getting worse',
            Icons.trending_up,
            _problemTrend == 'Getting worse',
                () => setState(() {
              _problemTrend = 'Getting worse';
            }),
          ),

          _choiceOption(
            'Getting better',
            Icons.trending_down,
            _problemTrend == 'Getting better',
                () => setState(() {
              _problemTrend = 'Getting better';
            }),
          ),

          _choiceOption(
            'Staying the same',
            Icons.horizontal_rule,
            _problemTrend == 'Staying the same',
                () => setState(() {
              _problemTrend = 'Staying the same';
            }),
          ),

          const SizedBox(height: 20),

          _questionTitle(
            '4. Is your pet currently receiving any treatment?',
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _choiceOption(
                  'Yes',
                  Icons.check_circle_outline,
                  _isUnderTreatment == true,
                      () => setState(() {
                    _isUnderTreatment = true;
                  }),
                  compact: true,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: _choiceOption(
                  'No',
                  Icons.cancel_outlined,
                  _isUnderTreatment == false,
                      () => setState(() {
                    _isUnderTreatment = false;
                  }),
                  compact: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Convert report values into readable list
  List<String> _listValue(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }

    if (value is String && value.trim().isNotEmpty) {
      return [value];
    }

    return [];
  }

  // Report section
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

  // AI report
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

        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: isSavingReport || reportSaved ? null : _saveReport,
            icon: isSavingReport
                ? const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Icon(reportSaved ? Icons.check : Icons.save_alt),
            label: Text(reportSaved ? 'Report Saved' : 'Save Report'),
            style: FilledButton.styleFrom(
              backgroundColor: purple,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),

        const SizedBox(height: 12),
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

  // Main screen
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

          // Clear deleted pet selection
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

                // Intro card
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
                        'AI-Based Disease Detection',
                        style: TextStyle(
                          color: ink,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Select a concern and upload a clear image. AI results depend on the configured disease-analysis backend.',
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
                      reportSaved = false;
                      errorMessage = null;
                      selectedImage = null;
                      selectedFileName = null;
                      uploadedImageUrl = null;

                      _problemController.clear();
                      _durationController.clear();
                      _problemTrend = null;
                      _isUnderTreatment = null;
                    });
                  },
                ),

                const SizedBox(height: 24),

                const Text('Select Disease / Concern', style: TextStyle(color: ink, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _diseaseCategory,
                  decoration: InputDecoration(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
                  items: const ['Skin Issue', 'Ear Infection', 'Eye Problem', 'Digestive Issue', 'Respiratory Issue', 'Other'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: isBusy ? null : (v) { if (v != null) setState(() { _diseaseCategory = v; report = null; reportSaved = false; }); },
                ),
                const SizedBox(height: 20),

                // Questionnaire added here
                _buildQuestionnaire(),

                const SizedBox(height: 24),

                const Text(
                  'Upload Pet Image',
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
                            child: Text(
                              'Unable to display image.',
                            ),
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
                          : 'Analyze Pet Image',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: purple,
                      disabledBackgroundColor:
                      purple.withOpacity(0.5),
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(errorMessage!, style: TextStyle(color: Colors.red.shade800)),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: isBusy || selectedImage == null ? null : _uploadAndAnalyze,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Retry Analysis'),
                              ),
                            ],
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
