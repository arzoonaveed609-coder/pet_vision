
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

const dogVaccines = [
  'Rabies',
  'DHPP',
  'Parvo',
  'Distemper',
  'Bordetella',
  'Leptospirosis',
];

const catVaccines = [
  'Rabies',
  'FVRCP',
  'Feline Leukemia',
  'Calicivirus',
  'Panleukopenia',
];

List<String> vaccinesFor(String petType) {
  return petType.toLowerCase().contains('cat')
      ? catVaccines
      : dogVaccines;
}

class VaccinationRecord {
  final String id;
  final String petId;
  final String petName;
  final String vaccine;
  final String notes;
  final DateTime date;

  const VaccinationRecord({
    required this.id,
    required this.petId,
    required this.petName,
    required this.vaccine,
    required this.date,
    this.notes = '',
  });

  factory VaccinationRecord.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data();
    final rawDate = data['date'];

    DateTime parsedDate;

    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is DateTime) {
      parsedDate = rawDate;
    } else {
      parsedDate = DateTime.now();
    }

    return VaccinationRecord(
      id: doc.id,
      petId: '${data['petId'] ?? ''}',
      petName: '${data['petName'] ?? ''}',
      vaccine: '${data['vaccine'] ?? 'Vaccine'}',
      notes: '${data['notes'] ?? ''}',
      date: parsedDate,
    );
  }

  String get displayName => '$vaccine Vaccine';

  bool get isUpcoming {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return date.isAfter(
      today.add(const Duration(days: 1)).subtract(
        const Duration(seconds: 1),
      ),
    );
  }

  bool get dueSoon {
    if (!isUpcoming) return false;

    final difference = date.difference(DateTime.now()).inDays;
    return difference <= 30;
  }
}

class VaccinationService {
  VaccinationService._();

  static final FirebaseFirestore _db =
      FirebaseFirestore.instance;

  static String _requireUserId() {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      throw Exception('Please sign in again.');
    }

    return uid;
  }

  static Stream<List<VaccinationRecord>> watch(
      String petId,
      ) {
    final uid = _requireUserId();

    return _db
        .collection('vaccinations')
        .where('ownerId', isEqualTo: uid)
        .where('petId', isEqualTo: petId)
        .snapshots()
        .map((snapshot) {
      final records = snapshot.docs
          .map(VaccinationRecord.fromDoc)
          .toList();

      records.sort((a, b) => a.date.compareTo(b.date));

      return records;
    });
  }

  static Future<List<VaccinationRecord>> fetch(
      String petId,
      ) async {
    final uid = _requireUserId();

    final snapshot = await _db
        .collection('vaccinations')
        .where('ownerId', isEqualTo: uid)
        .where('petId', isEqualTo: petId)
        .get();

    final records = snapshot.docs
        .map(VaccinationRecord.fromDoc)
        .toList();

    records.sort((a, b) => b.date.compareTo(a.date));

    return records;
  }

  static Future<void> add({
    required String petId,
    required String petName,
    required String vaccine,
    required DateTime date,
    String notes = '',
  }) async {
    final uid = _requireUserId();

    await _db.collection('vaccinations').add({
      'ownerId': uid,
      'petId': petId,
      'petName': petName,
      'vaccine': vaccine,
      'date': Timestamp.fromDate(
        DateTime(date.year, date.month, date.day),
      ),
      'notes': notes.trim(),
      'source': 'manual',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Adds a veterinarian recommendation to the actual
  // vaccination schedule and updates its recommendation status.
  static Future<void> addFromRecommendation({
    required String recommendationId,
  }) async {
    final uid = _requireUserId();

    final recommendationRef = _db
        .collection('vaccinationRecommendations')
        .doc(recommendationId);

    final recommendationSnapshot =
    await recommendationRef.get();

    if (!recommendationSnapshot.exists) {
      throw Exception('Vaccination recommendation not found.');
    }

    final data = recommendationSnapshot.data()!;

    if (data['ownerId'] != uid) {
      throw Exception(
        'This recommendation does not belong to your account.',
      );
    }

    final petId = '${data['petId'] ?? ''}';
    final vaccine = '${data['vaccine'] ?? ''}';
    final petName = '${data['petName'] ?? 'Pet'}';
    final notes = '${data['notes'] ?? ''}';

    if (petId.isEmpty || vaccine.trim().isEmpty) {
      throw Exception('Recommendation information is incomplete.');
    }

    final rawDate = data['recommendedDate'];

    DateTime? recommendedDate;

    if (rawDate is Timestamp) {
      recommendedDate = rawDate.toDate();
    } else if (rawDate is DateTime) {
      recommendedDate = rawDate;
    }

    if (recommendedDate == null) {
      throw Exception('Recommended date is missing.');
    }

    final vaccinationRef = _db
        .collection('vaccinations')
        .doc('vetrec_$recommendationId');

    await _db.runTransaction((transaction) async {
      final latestRecommendation =
      await transaction.get(recommendationRef);

      final existingVaccination =
      await transaction.get(vaccinationRef);

      if (!latestRecommendation.exists) {
        throw Exception('Recommendation no longer exists.');
      }

      final latestData = latestRecommendation.data()!;

      if (latestData['ownerId'] != uid) {
        throw Exception('You cannot add this recommendation.');
      }

      if (existingVaccination.exists) {
        throw Exception(
          'This recommendation is already in your vaccination schedule.',
        );
      }

      transaction.set(vaccinationRef, {
        'ownerId': uid,
        'petId': petId,
        'petName': petName,
        'vaccine': vaccine,
        'date': Timestamp.fromDate(
          DateTime(
            recommendedDate!.year,
            recommendedDate.month,
            recommendedDate.day,
          ),
        ),
        'notes': notes.trim(),
        'source': 'veterinarian_recommendation',
        'recommendationId': recommendationId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(recommendationRef, {
        'status': 'scheduled',
        'scheduledAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
