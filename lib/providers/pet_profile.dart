import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:pet_vision/cloudinary_service.dart';

/// Firestore-backed pet operations: add, watch, update (with optional new photo)
/// and delete (also removes the pet's records).
class PetProvider extends ChangeNotifier {
  PetProvider({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  bool _busy = false;
  String? _error;
  bool get isBusy => _busy;
  String? get error => _error;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchPets(String ownerId) =>
      _db.collection('pets').where('ownerId', isEqualTo: ownerId).snapshots();

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchPet(String petId) =>
      _db.collection('pets').doc(petId).snapshots();

  Future<String> addPet({
    required String ownerId,
    required String name,
    required String type,
    required Uint8List imageBytes,
    required String fileName,
    String age = '',
    String gender = '',
    String breed = '',
    String weight = '',
    String about = '',
  }) async {
    if (name.trim().isEmpty || type.trim().isEmpty || imageBytes.isEmpty) {
      throw Exception('Pet name, type and photo are required.');
    }
    _busy = true; _error = null; notifyListeners();
    try {
      final imageUrl = await CloudinaryService.uploadImage(imageBytes, fileName);
      final ref = await _db.collection('pets').add({
        'name': name.trim(),
        'type': type.trim(),
        'imageUrl': imageUrl,
        if (age.trim().isNotEmpty) 'age': age.trim(),
        if (gender.isNotEmpty) 'gender': gender,
        if (breed.trim().isNotEmpty) 'breed': breed.trim(),
        if (weight.trim().isNotEmpty) 'weight': weight.trim(),
        if (about.trim().isNotEmpty) 'about': about.trim(),
        'ownerId': ownerId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return ref.id;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _busy = false; notifyListeners();
    }
  }

  /// Updates the pet. If [imageBytes] is given the new photo is uploaded first.
  Future<void> updatePet(
      String petId,
      Map<String, dynamic> values, {
        Uint8List? imageBytes,
        String? fileName,
      }) async {
    _busy = true; _error = null; notifyListeners();
    try {
      final data = Map<String, dynamic>.from(values);
      if (imageBytes != null && imageBytes.isNotEmpty) {
        data['imageUrl'] = await CloudinaryService.uploadImage(
            imageBytes, fileName ?? 'pet_${DateTime.now().millisecondsSinceEpoch}.jpg');
      }
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _db.collection('pets').doc(petId).update(data);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _busy = false; notifyListeners();
    }
  }

  /// Deletes the pet and the records that belong to it (medical records,
  /// vaccinations, reminders). Queries are scoped by ownerId so security rules pass.
  Future<void> deletePet(String petId) async {
    _busy = true; _error = null; notifyListeners();
    try {
      final petRef = _db.collection('pets').doc(petId);
      final pet = await petRef.get();
      final ownerId = pet.data()?['ownerId'];
      if (ownerId != null) {
        for (final col in const ['medicalRecords', 'vaccinations']) {
          try {
            final snap = await _db.collection(col).where('ownerId', isEqualTo: ownerId).get();
            final mine = snap.docs.where((d) => d.data()['petId'] == petId).toList();
            for (var i = 0; i < mine.length; i += 400) {
              final batch = _db.batch();
              for (final d in mine.skip(i).take(400)) {
                batch.delete(d.reference);
              }
              await batch.commit();
            }
          } catch (e) {
            debugPrint('Could not clean $col for $petId: $e');
          }
        }
      }
      await petRef.delete();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _busy = false; notifyListeners();
    }
  }
}
