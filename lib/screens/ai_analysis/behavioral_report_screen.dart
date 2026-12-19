
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class BehavioralReportScreen extends StatelessWidget {
  final String reportId;
  final String petName;
  final String species;
  final Map<String, dynamic> result;
  final String mediaUrl;
  final String mediaType;
  final String reportDate;

  const BehavioralReportScreen({
    super.key,
    required this.reportId,
    required this.petName,
    required this.species,
    required this.result,
    this.mediaUrl = '',
    this.mediaType = 'video',
    this.reportDate = '',
  });

  String get mood {
    return (result['mood'] ??
        result['overallMood'] ??
        result['emotion'] ??
        result['summary'] ??
        'Mood could not be identified.')
        .toString();
  }

  List<String> get behaviors {
    final value = result['observedBehavior'] ??
        result['behavior'] ??
        result['behaviour'];

    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }

    if (value != null) {
      return [value.toString()];
    }

    return ['No specific behavior detected.'];
  }

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFF7965B5);
    const lavender = Color(0xFFF1EDFA);
    const ink = Color(0xFF29243B);

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),

      appBar: AppBar(
        backgroundColor: purple,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Behaviour Report',
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [

          const SizedBox(height: 12),

          const Center(
            child: CircleAvatar(
              radius: 35,
              backgroundColor: Color(0xFFE1F4E9),
              child: Icon(
                Icons.check_circle,
                color: Color(0xFF43A579),
                size: 55,
              ),
            ),
          ),

          const SizedBox(height: 16),

          const Center(
            child: Text(
              'Analysis Completed!',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: ink,
              ),
            ),
          ),

          const SizedBox(height: 7),

          Center(
            child: Text(
              '$petName\'s behavior analysis is ready.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ),

          if (reportDate.isNotEmpty) ...[
            const SizedBox(height: 8),
            Center(child: Text(reportDate, style: const TextStyle(color: Colors.grey))),
          ],

          const SizedBox(height: 20),

          if (mediaUrl.isNotEmpty && mediaType == 'image') ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                mediaUrl,
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox(
                  height: 100,
                  child: Center(child: Icon(Icons.broken_image_outlined)),
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],

          if (mediaUrl.isNotEmpty && mediaType == 'video') ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: lavender,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.videocam, color: purple, size: 28),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Video Link', style: TextStyle(
                      color: ink, fontWeight: FontWeight.bold, fontSize: 16,
                    )),
                  ),
                  FilledButton.icon(
                    onPressed: () async {
                      final uri = Uri.tryParse(mediaUrl);
                      if (uri == null || !await canLaunchUrl(uri)) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Video link could not be opened.')),
                          );
                        }
                        return;
                      }
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Open Video'),
                    style: FilledButton.styleFrom(backgroundColor: purple),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          Text(
            petName,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: ink,
            ),
          ),

          Text(
            species,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 20),

          // Pet Mood Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: lavender,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                const Row(
                  children: [
                    Icon(
                      Icons.mood,
                      color: purple,
                      size: 25,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Pet Mood',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: ink,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Text(
                  mood,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Behavior Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFE9E4F2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                const Row(
                  children: [
                    Icon(
                      Icons.pets,
                      color: purple,
                      size: 25,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Observed Behavior',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: ink,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                ...behaviors.map(
                      (behavior) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: purple,
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            behavior,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.5,
                              color: ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: lavender,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Report Summary', style: TextStyle(
                  color: ink, fontWeight: FontWeight.bold, fontSize: 16,
                )),
                const SizedBox(height: 8),
                Text(
                  (result['summary'] ?? result['insights'] ??
                      result['recommendation'] ?? mood).toString(),
                  style: const TextStyle(color: ink, height: 1.45),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'AI-generated behavioral observations '
                'are not a veterinary diagnosis.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 25),

          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                Navigator.popUntil(
                  context,
                      (route) => route.isFirst,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Back to Home',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
