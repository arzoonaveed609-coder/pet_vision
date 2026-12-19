import 'package:cloud_firestore/cloud_firestore.dart';

class SlotWindow {
  final int start, end; // 24h hours
  const SlotWindow(this.start, this.end);
}

class VetInfo {
  final String id, name, clinic, qualification, experience, city, photoUrl;
  final double? rating, lat, lng;
  final int reviews;
  final List<SlotWindow> windows;
  double? distanceKm;

  VetInfo({
    required this.id,
    required this.name,
    required this.clinic,
    required this.qualification,
    required this.experience,
    required this.city,
    required this.photoUrl,
    required this.rating,
    required this.reviews,
    required this.lat,
    required this.lng,
    required this.windows,
  });

  static const defaultWindows = [SlotWindow(9, 13), SlotWindow(14, 18)];

  factory VetInfo.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    final raw = m['slotWindows'];
    final windows = <SlotWindow>[];
    if (raw is List) {
      for (final w in raw) {
        if (w is Map && w['start'] is num && w['end'] is num) {
          windows.add(SlotWindow((w['start'] as num).toInt(), (w['end'] as num).toInt()));
        }
      }
    }
    return VetInfo(
      id: d.id,
      name: '${m['fullName'] ?? 'Veterinarian'}',
      clinic: '${m['clinicName'] ?? 'Veterinary Clinic'}',
      qualification: '${m['qualification'] ?? 'Not provided'}',
      experience: '${m['experience'] ?? ''}'.trim(),
      city: '${m['city'] ?? ''}',
      photoUrl: '${m['photoUrl'] ?? ''}',
      rating: (m['rating'] as num?)?.toDouble(),
      reviews: (m['reviewCount'] as num?)?.toInt() ?? 0,
      lat: (m['latitude'] as num?)?.toDouble(),
      lng: (m['longitude'] as num?)?.toDouble(),
      windows: windows.isEmpty ? defaultWindows : windows,
    );
  }

  String get experienceText {
    if (experience.isEmpty) return 'Not provided';
    return RegExp(r'^\d+$').hasMatch(experience) ? '$experience Years' : experience;
  }

  String get ratingText => rating == null ? 'New' : '${rating!.toStringAsFixed(1)} ($reviews reviews)';
}
