import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Aggregates only saved AI report values; no sample percentages are shown.
class BehaviorSummaryScreen extends StatelessWidget {
  final String petId;
  const BehaviorSummaryScreen({super.key, required this.petId});

  static const purple = Color(0xFF7652C8);
  static const labels = <String>['Happy', 'Calm', 'Anxious', 'Other'];

  String _mood(Map<String, dynamic> result) {
    final raw = (result['mood'] ?? result['overallMood'] ?? result['emotion'] ?? '').toString().toLowerCase();
    if (raw.contains('happy') || raw.contains('playful') || raw.contains('positive')) return 'Happy';
    if (raw.contains('calm') || raw.contains('relaxed') || raw.contains('rest')) return 'Calm';
    if (raw.contains('anxious') || raw.contains('stress') || raw.contains('fear')) return 'Anxious';
    return 'Other';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please login first.')));
    }
    final videoStream = FirebaseFirestore.instance.collection('behaviorAnalyses')
        .where('ownerId', isEqualTo: user.uid).where('petId', isEqualTo: petId).snapshots();
    final imageStream = FirebaseFirestore.instance.collection('skinAnalyses')
        .where('ownerId', isEqualTo: user.uid).where('petId', isEqualTo: petId).snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text('Behaviour Summary')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: videoStream,
        builder: (context, videos) {
          if (videos.hasError) return const Center(child: Text('Unable to load summary.'));
          if (!videos.hasData) return const Center(child: CircularProgressIndicator());
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: imageStream,
            builder: (context, images) {
              if (images.hasError) return const Center(child: Text('Unable to load summary.'));
              if (!images.hasData) return const Center(child: CircularProgressIndicator());

              final docs = [...videos.data!.docs, ...images.data!.docs];
              final counts = <String, int>{for (final label in labels) label: 0};
              for (final doc in docs) {
                final value = doc.data()['result'];
                if (value is Map) counts[_mood(Map<String, dynamic>.from(value))] =
                    counts[_mood(Map<String, dynamic>.from(value))]! + 1;
              }
              final total = docs.length;

              return ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Row(children: [
                          Icon(Icons.insights, color: purple),
                          SizedBox(width: 10),
                          Text('Pet Behaviour Overview', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                        ]),
                        const SizedBox(height: 8),
                        Text('$total saved ${total == 1 ? 'analysis' : 'analyses'}',
                            style: const TextStyle(color: Colors.black54)),
                        const SizedBox(height: 18),
                        if (total == 0)
                          const Text('No saved analysis is available yet. Complete an AI analysis to build this summary.')
                        else
                          ...labels.map((label) {
                            final count = counts[label]!;
                            final fraction = count / total;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
                                  Text('${(fraction * 100).round()}%  ($count)'),
                                ]),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: fraction,
                                    minHeight: 9,
                                    backgroundColor: const Color(0xFFEDE8F7),
                                    color: purple,
                                  ),
                                ),
                              ]),
                            );
                          }),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Summary is calculated from saved AI report mood labels. Reports without a recognized mood are grouped under Other.',
                    style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.4),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
