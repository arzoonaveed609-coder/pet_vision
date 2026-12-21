import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

const dogVaccines = ['Rabies', 'DHPP', 'Parvo', 'Distemper', 'Bordetella', 'Leptospirosis'];
const catVaccines = ['Rabies', 'FVRCP', 'Feline Leukemia', 'Calicivirus', 'Panleukopenia'];

List<String> vaccinesFor(String petType) =>
    petType.toLowerCase().contains('cat') ? catVaccines : dogVaccines;

class VaccinationRecord {
  final String id, petId, petName, vaccine, notes;
  final DateTime date;
  const VaccinationRecord({
    required this.id,
    required this.petId,
    required this.petName,
    required this.vaccine,
    required this.date,
    this.notes = '',
  });

  factory VaccinationRecord.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    return VaccinationRecord(
      id: d.id,
      petId: '${m['petId'] ?? ''}',
      petName: '${m['petName'] ?? ''}',
      vaccine: '${m['vaccine'] ?? 'Vaccine'}',
      notes: '${m['notes'] ?? ''}',
      date: (m['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  String get displayName => '$vaccine Vaccine';

  /// A record dated after today is "upcoming"; today or earlier is "completed".
  bool get isUpcoming {
    final n = DateTime.now();
    return date.isAfter(DateTime(n.year, n.month, n.day, 23, 59, 59));
  }

  bool get dueSoon => isUpcoming && date.difference(DateTime.now()).inDays <= 30;
}

class VaccinationService {
  VaccinationService._();

  static Stream<List<VaccinationRecord>> watch(String petId) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Stream.error(Exception('Please sign in again.'));
    }

    return FirebaseFirestore.instance
        .collection('vaccinations')
        .where('ownerId', isEqualTo: user.uid)
        .where('petId', isEqualTo: petId)
        .snapshots()
        .map((s) {
      final list = s.docs.map(VaccinationRecord.fromDoc).toList();
      list.sort((a, b) => a.date.compareTo(b.date));
      return list;
    });
  }

  static Future<List<VaccinationRecord>> fetch(String petId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please sign in again.');
    }

    final s = await FirebaseFirestore.instance
        .collection('vaccinations')
        .where('ownerId', isEqualTo: user.uid)
        .where('petId', isEqualTo: petId)
        .get();

    final list = s.docs.map(VaccinationRecord.fromDoc).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  static Future<void> add({
    required String petId,
    required String petName,
    required String vaccine,
    required DateTime date,
    String notes = '',
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please sign in again.');
    }

    await FirebaseFirestore.instance.collection('vaccinations').add({
      'ownerId': user.uid,
      'petId': petId,
      'petName': petName,
      'vaccine': vaccine,
      'date': Timestamp.fromDate(
        DateTime(date.year, date.month, date.day),
      ),
      'notes': notes.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
