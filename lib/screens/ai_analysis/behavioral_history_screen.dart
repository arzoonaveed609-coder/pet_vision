import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'behavioral_report_screen.dart';

/// Shows saved image and video analyses together. Image reports are stored in
/// skinAnalyses by the existing analysis service; video reports in behaviorAnalyses.
class BehavioralHistoryScreen extends StatefulWidget {
  final String petId;

  const BehavioralHistoryScreen({super.key, required this.petId});

  @override
  State<BehavioralHistoryScreen> createState() => _BehavioralHistoryScreenState();
}

class _BehavioralHistoryScreenState extends State<BehavioralHistoryScreen> {
  String filter = 'All';
  static const purple = Color(0xFF7652C8);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Behaviour History')),
        body: const Center(child: Text('Please login first.')),
      );
    }

    final videoStream = FirebaseFirestore.instance
        .collection('behaviorAnalyses')
        .where('ownerId', isEqualTo: user.uid)
        .where('petId', isEqualTo: widget.petId)
        .snapshots();
    final imageStream = FirebaseFirestore.instance
        .collection('skinAnalyses')
        .where('ownerId', isEqualTo: user.uid)
        .where('petId', isEqualTo: widget.petId)
        .snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text('Behaviour History')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: videoStream,
        builder: (context, videoSnapshot) {
          if (videoSnapshot.hasError) {
            return const Center(child: Text('Unable to load video reports.'));
          }
          if (!videoSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: imageStream,
            builder: (context, imageSnapshot) {
              if (imageSnapshot.hasError) {
                return const Center(child: Text('Unable to load image reports.'));
              }
              if (!imageSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final reports = <Map<String, dynamic>>[];
              for (final doc in videoSnapshot.data!.docs) {
                reports.add({'id': doc.id, 'collection': 'behaviorAnalyses', ...doc.data()});
              }
              for (final doc in imageSnapshot.data!.docs) {
                reports.add({'id': doc.id, 'collection': 'skinAnalyses', ...doc.data()});
              }
              reports.sort((a, b) {
                final at = a['createdAt'];
                final bt = b['createdAt'];
                final am = at is Timestamp ? at.millisecondsSinceEpoch : 0;
                final bm = bt is Timestamp ? bt.millisecondsSinceEpoch : 0;
                return bm.compareTo(am);
              });

              final shown = reports.where((item) {
                final type = (item['mediaType'] ?? '').toString().toLowerCase();
                if (filter == 'Images') return type == 'image';
                if (filter == 'Videos') return type == 'video';
                return true;
              }).toList();

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      children: ['All', 'Images', 'Videos'].map((value) {
                        final selected = filter == value;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              label: Center(child: Text(value)),
                              selected: selected,
                              selectedColor: purple,
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) => setState(() => filter = value),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  Expanded(
                    child: shown.isEmpty
                        ? Center(child: Text('No ${filter == 'All' ? '' : filter.toLowerCase() + ' '}reports found.'))
                        : ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: shown.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final data = shown[index];
                        final result = data['result'] is Map
                            ? Map<String, dynamic>.from(data['result'] as Map)
                            : <String, dynamic>{};
                        final date = data['createdAt'];
                        final dateText = date is Timestamp
                            ? date.toDate().toLocal().toString().split('.').first
                            : 'Date unavailable';
                        final mediaType = (data['mediaType'] ?? 'image').toString();
                        final petName = (data['petName'] ?? 'Pet').toString();

                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(12),
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFF0EBFA),
                              child: Icon(
                                mediaType == 'video' ? Icons.videocam : Icons.image,
                                color: purple,
                              ),
                            ),
                            title: Text(
                              (result['mood'] ?? result['overallMood'] ??
                                  result['issue'] ?? result['diagnosis'] ?? 'AI Analysis').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text('$petName • $dateText'),
                            trailing: const Icon(Icons.chevron_right, color: purple),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BehavioralReportScreen(
                                  reportId: data['id'].toString(),
                                  petName: petName,
                                  species: (data['species'] ?? '').toString(),
                                  result: result,
                                  mediaUrl: (data['mediaUrl'] ?? '').toString(),
                                  mediaType: mediaType,
                                  reportDate: dateText,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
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
