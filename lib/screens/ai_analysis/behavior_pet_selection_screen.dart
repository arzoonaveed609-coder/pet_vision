import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'media_upload_screen.dart';
import 'behavioral_history_screen.dart';
import 'behavior_summary_screen.dart';

/// Entry point for behavioural analysis. A pet is selected before media upload,
/// so the dashboard can never start an analysis with an empty petId.
class BehaviorPetSelectionScreen extends StatelessWidget {
  const BehaviorPetSelectionScreen({super.key});

  static const purple = Color(0xFF7652C8);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please login first.')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Select Pet')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('pets')
            .where('ownerId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load your pets. Please try again.'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final pets = snapshot.data?.docs ?? [];
          if (pets.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.pets, size: 54, color: purple),
                  const SizedBox(height: 12),
                  const Text('Add a pet before starting an analysis.', textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Back to Home'),
                  ),
                ]),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: pets.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final doc = pets[index];
              final data = doc.data();
              final name = (data['name'] ?? 'My Pet').toString();
              final species = (data['type'] ?? 'Pet').toString();
              final imageUrl = (data['imageUrl'] ?? '').toString();
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 27,
                          backgroundImage: imageUrl.startsWith('http') ? NetworkImage(imageUrl) : null,
                          child: imageUrl.startsWith('http') ? null : const Icon(Icons.pets),
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(species),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BehavioralHistoryScreen(petId: doc.id),
                                ),
                              ),
                              icon: const Icon(Icons.history),
                              label: const Text('View History'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MediaUploadScreen(
                                    petId: doc.id,
                                    petName: name,
                                    species: species,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.analytics_outlined),
                              label: const Text('Analyze'),
                              style: FilledButton.styleFrom(backgroundColor: purple),
                            ),
                          ),
                        ],
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BehaviorSummaryScreen(petId: doc.id),
                            ),
                          ),
                          icon: const Icon(Icons.pie_chart_outline),
                          label: const Text('Behaviour Summary'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
