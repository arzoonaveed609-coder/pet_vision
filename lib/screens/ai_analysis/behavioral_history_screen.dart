import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'behavioral_report_screen.dart';

class BehavioralHistoryScreen extends StatelessWidget {
  final String petId;

  const BehavioralHistoryScreen({
    super.key,
    required this.petId,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Analysis History')),
        body: const Center(child: Text('Please login first.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Behaviour History'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('behaviorAnalyses')
            .where('ownerId', isEqualTo: user.uid)
            .where('petId', isEqualTo: petId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load history.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(
              child: Text('No analysis history found.'),
            );
          }

          docs.sort((a, b) {
            final aTime =
            (a.data() as Map<String, dynamic>)['createdAt']
            as Timestamp?;
            final bTime =
            (b.data() as Map<String, dynamic>)['createdAt']
            as Timestamp?;

            return (bTime?.millisecondsSinceEpoch ?? 0)
                .compareTo(aTime?.millisecondsSinceEpoch ?? 0);
          });

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;

              final result = Map<String, dynamic>.from(
                data['result'] ?? {},
              );

              final date = data['createdAt'] as Timestamp?;

              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.pets),
                  ),
                  title: Text(
                    data['petName'] ?? 'Pet Analysis',
                  ),
                  subtitle: Text(
                    date == null
                        ? 'Date unavailable'
                        : date.toDate().toString().split('.').first,
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => BehavioralReportScreen(
                            reportId: doc.id,
                            petName: data['petName'] ?? '',
                            species: data['species'] ?? '',
                            result: result,
                          )
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}