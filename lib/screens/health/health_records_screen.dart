import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class HealthRecordsScreen extends StatelessWidget {
  final String ownerId;
  const HealthRecordsScreen({super.key, required this.ownerId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),
      appBar: AppBar(title: const Text('Health & AI Records')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('aiMedia')
            .where('ownerId', isEqualTo: ownerId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Could not load records: ${snapshot.error}'));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: pvPurple));
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Padding(
              padding: EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircleAvatar(radius: 38, backgroundColor: pvLavender, child: Icon(Icons.favorite_border, color: pvPurple, size: 38)),
                SizedBox(height: 12),
                Text('No health records yet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                SizedBox(height: 5),
                Text('Uploaded AI analysis media will appear here.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
              ]),
            ));
          }
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const Text('Your records', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: pvInk)),
              const SizedBox(height: 6),
              const Text('Media uploaded for your pet analysis.', style: TextStyle(color: Colors.black54)),
              const SizedBox(height: 14),
              ...docs.map((doc) {
                final d = doc.data();
                final type = d['mediaType']?.toString() ?? 'media';
                final status = d['analysisStatus']?.toString() ?? 'uploaded';
                final name = d['petName']?.toString() ?? 'Pet';
                final file = d['fileName']?.toString() ?? 'Uploaded file';
                final url = d['mediaUrl']?.toString() ?? '';
                return Card(
                  color: Colors.white, elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: pvLavender, child: Icon(type == 'video' ? Icons.videocam_outlined : Icons.image_outlined, color: pvPurple)),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('$file\nStatus: $status', maxLines: 2, overflow: TextOverflow.ellipsis),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(Icons.open_in_new, color: pvPurple),
                      onPressed: url.isEmpty ? null : () => showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Media URL'),
                          content: SelectableText(url),
                          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
