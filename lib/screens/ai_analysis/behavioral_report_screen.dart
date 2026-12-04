import 'package:flutter/material.dart';

class BehavioralReportScreen extends StatelessWidget {
  final String reportId;
  final String petName;
  final String species;
  final Map<String, dynamic> result;

  const BehavioralReportScreen({
    super.key,
    required this.reportId,
    required this.petName,
    required this.species,
    required this.result,
  });

  Widget buildSection(String title, dynamic value) {
    List<String> items = [];

    if (value is List) {
      items = value.map((e) => e.toString()).toList();
    } else if (value != null) {
      items = [value.toString()];
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              const Text('No information available.')
            else
              ...items.map(
                    (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Text('• $item'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final urgency = result['urgency']?.toString() ?? 'Not specified';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Behaviour Report'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '$petName - $species',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          Card(
            child: ListTile(
              title: const Text('Attention level'),
              subtitle: Text(urgency),
              leading: const Icon(Icons.info_outline),
            ),
          ),

          buildSection('Overall Summary', result['summary']),
          buildSection(
            'Observed Behaviour',
            result['observedBehavior'],
          ),
          buildSection(
            'Possible Reasons',
            result['possibleReasons'],
          ),
          buildSection(
            'Potential Health Concerns',
            result['healthConcerns'],
          ),
          buildSection(
            'Recommendations',
            result['recommendations'],
          ),
          buildSection('Veterinary Guidance', result['vetAdvice']),
          buildSection('Analysis Limitations', result['limitations']),

          const SizedBox(height: 10),

          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Important: This is an AI-generated observation, '
                    'not a veterinary diagnosis. Contact a veterinarian '
                    'if your pet has concerning, persistent, or worsening signs.',
              ),
            ),
          ),

          const SizedBox(height: 15),

          OutlinedButton(
            onPressed: () => Navigator.popUntil(
              context,
                  (route) => route.isFirst,
            ),
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }
}