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

  Widget buildField(
      String label,
      TextEditingController controller,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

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

  void continueToAnalysis() {
    if (ageController.text.trim().isEmpty ||
        behaviorController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter pet age and behaviour details.',
          ),
        ),
      );
      return;
    }

    final answers = {
      'petAge': ageController.text.trim(),
      'behaviorDescription': behaviorController.text.trim(),
      'duration': duration,
      'appetite': appetite,
      'activity': activity,
      'sleep': sleep,
      'additionalNotes': notesController.text.trim(),
    };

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

          buildField('Pet age', ageController),

          buildField(
            'Describe the unusual behaviour',
            behaviorController,
          ),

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

          buildField(
            'Other symptoms or notes (optional)',
            notesController,
          ),

          const SizedBox(height: 15),

          ElevatedButton(
            onPressed: continueToAnalysis,
            child: const Text('Analyze Pet Behaviour'),
          ),
        ],
      ),
    );
  }
}