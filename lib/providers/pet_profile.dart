import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:pet_vision/cloudinary_service.dart';

/// Firestore-backed pet profile operations. Existing `pets` schema is retained.
class PetProvider extends ChangeNotifier {
  PetProvider({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  bool _busy = false;
  String? _error;
  bool get isBusy => _busy;
  String? get error => _error;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchPets(String ownerId) => _db
      .collection('pets').where('ownerId', isEqualTo: ownerId).snapshots();

  Future<String> addPet({required String ownerId, required String name,
    required String type, required Uint8List imageBytes, required String fileName}) async {
    if (name.trim().isEmpty || type.trim().isEmpty || imageBytes.isEmpty) {
      throw Exception('Pet name, type and image are required.');
    }
    _busy = true; _error = null; notifyListeners();
    try {
      final imageUrl = await CloudinaryService.uploadImage(imageBytes, fileName);
      final ref = await _db.collection('pets').add({
        'name': name.trim(), 'type': type.trim(), 'imageUrl': imageUrl,
        'ownerId': ownerId, 'createdAt': FieldValue.serverTimestamp(),
      });
      return ref.id;
    } catch (e) { _error = e.toString(); rethrow; }
    finally { _busy = false; notifyListeners(); }
  }

  Future<void> updatePet(String petId, Map<String, dynamic> values) async {
    await _db.collection('pets').doc(petId).update(values);
  }
  Future<void> deletePet(String petId) async {
    await _db.collection('pets').doc(petId).delete();
  }
}
