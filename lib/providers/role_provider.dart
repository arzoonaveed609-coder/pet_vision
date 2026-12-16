
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class RoleProvider extends ChangeNotifier {
  RoleProvider({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  bool _busy = false;
  String? _error;
  bool get isBusy => _busy;
  String? get error => _error;

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchProfile(String uid) =>
      _db.collection('users').doc(uid).snapshots();

  Future<void> saveRoleProfile({
    required String uid,
    required String email,
    required String role,
    required String fullName,
    Map<String, dynamic> extra = const {},
  }) async {
    if (!const ['pet_owner', 'veterinarian', 'service_provider'].contains(role)) {
      throw ArgumentError('Unsupported account role.');
    }
    _busy = true; _error = null; notifyListeners();
    try {
      final ref = _db.collection('users').doc(uid);
      final existing = await ref.get();
      await ref.set({
        'uid': uid,
        'email': email,
        'fullName': fullName.trim(),
        'role': role,
        'verificationStatus': role == 'pet_owner' ? 'approved' : 'pending',
        'updatedAt': FieldValue.serverTimestamp(),
        if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
        ...extra,
      }, SetOptions(merge: true));
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _busy = false; notifyListeners();
    }
  }

  Future<void> updateVerification(String uid, String status) async {
    if (!const ['approved', 'rejected', 'pending'].contains(status)) {
      throw ArgumentError('Invalid verification status.');
    }
    await _db.collection('users').doc(uid).update({
      'verificationStatus': status,
      'verifiedAt': status == 'approved' ? FieldValue.serverTimestamp() : null,
    });
  }
}
