
import 'package:cloud_firestore/cloud_firestore.dart';

class SlotWindow {
  final int start;
  final int end;

  const SlotWindow(this.start, this.end);
}

class VetInfo {
  final String id;
  final String name;
  final String clinic;
  final String qualification;
  final String experience;
  final String city;
  final String photoUrl;
  final String verificationStatus;

  final double? rating;
  final double? lat;
  final double? lng;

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
    required this.verificationStatus,
    required this.rating,
    required this.reviews,
    required this.lat,
    required this.lng,
    required this.windows,
  });

  static const defaultWindows = [
    SlotWindow(9, 13),
    SlotWindow(14, 18),
  ];

  static String readText(
      Map<String, dynamic> data,
      List<String> keys, {
        String fallback = 'Not provided',
      }) {
    for (final key in keys) {
      final value = data[key];

      if (value != null) {
        final text = value.toString().trim();

        if (text.isNotEmpty &&
            text.toLowerCase() != 'not provided' &&
            text.toLowerCase() != 'null') {
          return text;
        }
      }
    }

    return fallback;
  }

  factory VetInfo.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> d,
      ) {
    final m = d.data() ?? {};

    final raw = m['slotWindows'];
    final windows = <SlotWindow>[];

    if (raw is List) {
      for (final w in raw) {
        if (w is Map &&
            w['start'] is num &&
            w['end'] is num) {
          windows.add(
            SlotWindow(
              (w['start'] as num).toInt(),
              (w['end'] as num).toInt(),
            ),
          );
        }
      }
    }

    final ratingValue = m['rating'];
    final latitude = m['latitude'];
    final longitude = m['longitude'];

    return VetInfo(
      id: d.id,

      name: readText(
        m,
        ['fullName', 'name', 'fullname'],
        fallback: 'Veterinarian',
      ),

      clinic: readText(
        m,
        ['clinicName', 'clinic'],
        fallback: 'Veterinary Clinic',
      ),

      qualification: readText(
        m,
        ['qualification', 'degree'],
      ),

      experience: readText(
        m,
        ['experience', 'experienceYears'],
      ),

      city: readText(
        m,
        ['city', 'clinicArea', 'area', 'address'],
      ),

      photoUrl: readText(
        m,
        ['photoUrl', 'profileImage'],
        fallback: '',
      ),

      verificationStatus: readText(
        m,
        ['verificationStatus'],
        fallback: 'pending',
      ),

      rating: ratingValue is num
          ? ratingValue.toDouble()
          : null,

      reviews: m['reviewCount'] is num
          ? (m['reviewCount'] as num).toInt()
          : 0,

      lat: latitude is num
          ? latitude.toDouble()
          : null,

      lng: longitude is num
          ? longitude.toDouble()
          : null,

      windows: windows.isEmpty
          ? defaultWindows
          : windows,
    );
  }

  bool get isVerified =>
      verificationStatus.trim().toLowerCase() == 'approved';

  String get experienceText {
    if (experience.isEmpty ||
        experience.toLowerCase() == 'not provided') {
      return 'Not provided';
    }

    return RegExp(r'^\d+$').hasMatch(experience)
        ? '$experience Years'
        : experience;
  }

  String get ratingText {
    return rating == null
        ? 'New'
        : '${rating!.toStringAsFixed(1)} ($reviews reviews)';
  }
}
