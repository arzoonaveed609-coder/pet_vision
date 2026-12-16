
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class HealthRecordsScreen extends StatelessWidget {
  final String ownerId;
  const HealthRecordsScreen({super.key, required this.ownerId});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),
      appBar: AppBar(title: const Text('Pet Health Records'), bottom: const TabBar(tabs: [
        Tab(icon: Icon(Icons.auto_awesome), text: 'AI Reports'),
        Tab(icon: Icon(Icons.medical_information_outlined), text: 'Vet Consultations'),
      ])),
      body: TabBarView(children: [
        _AiMediaRecords(ownerId: ownerId),
        _VetMedicalRecords(ownerId: ownerId),
      ]),
    ),
  );
}


class _AiMediaRecords extends StatelessWidget {
  final String ownerId;

  const _AiMediaRecords({required this.ownerId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('aiMedia')
          .where('ownerId', isEqualTo: ownerId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Could not load AI records: ${snapshot.error}',
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              color: pvPurple,
            ),
          );
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const Center(
            child: Text('No AI analysis uploads yet.'),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: docs.map((doc) {
            final d = doc.data();
            final type = '${d['mediaType'] ?? 'media'}';

            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: pvLavender,
                  child: Icon(
                    type == 'video'
                        ? Icons.videocam
                        : Icons.image,
                    color: pvPurple,
                  ),
                ),
                title: Text(
                  '${d['petName'] ?? 'Pet'}',
                ),
                subtitle: Text(
                  "${d['fileName'] ?? 'Uploaded media'} • "
                      "${d['analysisStatus'] ?? 'uploaded'}",
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.open_in_new),
                  onPressed: () {
                    final url = '${d['mediaUrl'] ?? ''}';

                    if (url.isNotEmpty) {
                      showDialog(
                        context: context,
                        builder: (dialogContext) {
                          return AlertDialog(
                            title: const Text('Uploaded media URL'),
                            content: SelectableText(url),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(dialogContext);
                                },
                                child: const Text('Close'),
                              ),
                            ],
                          );
                        },
                      );
                    }
                  },
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}



class _VetMedicalRecords extends StatelessWidget {
  final String ownerId;

  const _VetMedicalRecords({required this.ownerId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('medicalRecords')
          .where('ownerId', isEqualTo: ownerId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Could not load consultation records: ${snapshot.error}',
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: pvPurple),
          );
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const Center(
            child: Text('No veterinarian consultation records yet.'),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: docs.map((doc) {
            final d = doc.data();

            return Card(
              child: ExpansionTile(
                leading: const CircleAvatar(
                  backgroundColor: pvLavender,
                  child: Icon(
                    Icons.medical_services,
                    color: pvPurple,
                  ),
                ),
                title: Text(
                  "${d['petName'] ?? 'Pet'} • ${d['diagnosis'] ?? 'Consultation'}",
                ),
                subtitle: Text(
                  "Treatment: ${d['treatment'] ?? 'Not provided'}",
                ),
                childrenPadding:
                const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Prescription: ${d['prescription'] ?? 'Not provided'}",
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
