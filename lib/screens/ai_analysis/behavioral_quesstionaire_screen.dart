
import 'package:flutter/material.dart';

import 'ai_analysis_screen.dart';

class BehaviorQuestionnaireScreen extends StatefulWidget {
  final String petId;
  final String petName;
  final String species;
  final String mediaId;
  final String mediaUrl;
  final String fileName;
  final String mediaType;

  const BehaviorQuestionnaireScreen({
    super.key,
    required this.petId,
    required this.petName,
    required this.species,
    required this.mediaId,
    required this.mediaUrl,
    required this.fileName,
    required this.mediaType,
  });

  @override
  State<BehaviorQuestionnaireScreen> createState() =>
      _BehaviorQuestionnaireScreenState();
}

class _BehaviorQuestionnaireScreenState
    extends State<BehaviorQuestionnaireScreen> {
  final ageController = TextEditingController();
  final behaviorController = TextEditingController();
  final notesController = TextEditingController();

  String duration = 'Today';
  String appetite = 'Normal';
  String activity = 'Normal';
  String sleep = 'Normal';

  @override
  void dispose() {
    ageController.dispose();
    behaviorController.dispose();
    notesController.dispose();
    super.dispose();
  }

  // Text field with optional numeric keyboard
  Widget buildField(
      String label,
      TextEditingController controller, {
        bool isNumber = false,
        bool isRequired = false,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        keyboardType: isNumber
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: isRequired
              ? const Icon(Icons.star, size: 10, color: Colors.red)
              : null,
        ),
      ),
    );
  }

  // Dropdown field
  Widget buildDropdown(
      String label,
      String value,
      List<String> options,
      ValueChanged<String?> onChanged,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: options.map((item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(item),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  // Validate and continue
  void continueToAnalysis() {
    final ageText = ageController.text.trim();
    final behavior = behaviorController.text.trim();

    // Validate age
    final double? age = double.tryParse(ageText);

    if (ageText.isEmpty || age == null || !age.isFinite || age <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter a valid pet age (e.g. 2 or 1.5).',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Validate behaviour description
    if (behavior.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please describe your pet behaviour.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Questionnaire answers
    final answers = {
      'petAge': age,
      'behaviorDescription': behavior,
      'duration': duration,
      'appetite': appetite,
      'activity': activity,
      'sleep': sleep,
      'additionalNotes': notesController.text.trim(),
    };

    // Navigate to AI analysis screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AIAnalysisScreen(
          petId: widget.petId,
          petName: widget.petName,
          species: widget.species,
          mediaId: widget.mediaId,
          mediaUrl: widget.mediaUrl,
          fileName: widget.fileName,
          mediaType: widget.mediaType,
          questionnaire: answers,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pet Behaviour Questions'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Tell us about ${widget.petName}',
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 20),

          // Pet age - numeric input
          buildField(
            'Pet age (years)',
            ageController,
            isNumber: true,
            isRequired: true,
          ),

          // Behaviour description
          buildField(
            'Describe the unusual behaviour',
            behaviorController,
            isRequired: true,
          ),

          // Duration
          buildDropdown(
            'When did it start?',
            duration,
            [
              'Today',
              'Yesterday',
              'Few days ago',
              'More than a week',
            ],
                (value) {
              if (value != null) {
                setState(() => duration = value);
              }
            },
          ),

          // Appetite
          buildDropdown(
            'Eating behaviour',
            appetite,
            [
              'Normal',
              'Eating less',
              'Eating more',
              'Not eating',
            ],
                (value) {
              if (value != null) {
                setState(() => appetite = value);
              }
            },
          ),

          // Activity
          buildDropdown(
            'Activity level',
            activity,
            [
              'Normal',
              'Less active',
              'More active',
              'Restless',
            ],
                (value) {
              if (value != null) {
                setState(() => activity = value);
              }
            },
          ),

          // Sleep
          buildDropdown(
            'Sleeping behaviour',
            sleep,
            [
              'Normal',
              'Sleeping more',
              'Sleeping less',
              'Disturbed',
            ],
                (value) {
              if (value != null) {
                setState(() => sleep = value);
              }
            },
          ),

          // Additional notes
          buildField(
            'Other symptoms or notes (optional)',
            notesController,
          ),

          const SizedBox(height: 15),

          // Analyze button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: continueToAnalysis,
              child: const Text(
                'Analyze Pet Behaviour',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
