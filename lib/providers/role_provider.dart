
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class RoleProvider extends ChangeNotifier {
  RoleProvider({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  bool _busy = false;
  String? _error;

  bool get isBusy => _busy;
  String? get error => _error;

  static const List<String> allowedRoles = [
    'pet_owner',
    'veterinarian',
    'service_provider',
  ];

  // =========================================
  // WATCH USER PROFILE
  // =========================================

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchProfile(
      String uid,
      ) {
    return _db.collection('users').doc(uid).snapshots();
  }

  // =========================================
  // SAVE OR UPDATE ROLE PROFILE
  // =========================================

  Future<void> saveRoleProfile({
    required String uid,
    required String email,
    required String role,
    required String fullName,
    Map<String, dynamic> extra = const {},
  }) async {
    final selectedRole = role.trim().toLowerCase();

    // STEP 1: VALIDATION

    if (!allowedRoles.contains(selectedRole)) {
      throw ArgumentError(
        'Unsupported account role: $selectedRole',
      );
    }

    if (uid.trim().isEmpty) {
      throw ArgumentError('User UID is required.');
    }

    if (fullName.trim().length < 2) {
      throw ArgumentError('A valid full name is required.');
    }

    _busy = true;
    _error = null;
    notifyListeners();

    try {
      // STEP 2: VERIFY AUTHENTICATION

      final currentUser = FirebaseAuth.instance.currentUser;
      final authUid = currentUser?.uid;

      debugPrint('========== PETVISION ROLE DEBUG ==========');
      debugPrint('AUTH UID: $authUid');
      debugPrint('DOCUMENT UID: $uid');
      debugPrint('SELECTED ROLE: $selectedRole');

      if (authUid == null) {
        throw StateError(
          'No authenticated Firebase user found.',
        );
      }

      if (authUid != uid) {
        throw StateError(
          'Firebase Auth UID does not match profile document UID.',
        );
      }

      final ref = _db.collection('users').doc(uid);

      // STEP 3: READ EXISTING PROFILE

      final existing = await ref.get();

      debugPrint(
        'PROFILE READ SUCCESS: exists=${existing.exists}',
      );

      // STEP 4: FILTER EDITABLE FIELDS

      const allowedProfileFields = {
        'qualification',
        'experience',
        'clinicName',
        'city',
        'latitude',
        'longitude',
        'businessName',
      };

      final safeExtra = <String, dynamic>{};

      for (final entry in extra.entries) {
        if (allowedProfileFields.contains(entry.key)) {
          safeExtra[entry.key] = entry.value;
        }
      }

      // =========================================
      // STEP 5: CREATE NEW PROFILE
      // =========================================

      if (!existing.exists) {
        final profileData = <String, dynamic>{
          ...safeExtra,
          'uid': uid,
          'email': email.trim(),
          'fullName': fullName.trim(),
          'role': selectedRole,
          'verificationStatus':
          selectedRole == 'pet_owner'
              ? 'approved'
              : 'pending',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        debugPrint(
          'NEW PROFILE KEYS: ${profileData.keys.toList()}',
        );

        await ref.set(profileData);

        debugPrint('NEW PROFILE CREATED SUCCESSFULLY');
      } else {
        // =========================================
        // STEP 6: UPDATE EXISTING PROFILE
        // =========================================

        final oldData = existing.data() ?? {};

        final oldRole = oldData['role']
            ?.toString()
            .trim()
            .toLowerCase();

        final oldStatus = oldData['verificationStatus']
            ?.toString()
            .trim()
            .toLowerCase();

        // Validate existing role.
        // Never silently change an existing role.

        if (oldRole != null && oldRole.isNotEmpty) {
          if (!allowedRoles.contains(oldRole)) {
            throw StateError(
              'Invalid existing Firestore role: "$oldRole".',
            );
          }

          if (oldRole != selectedRole) {
            throw StateError(
              'Selected role does not match existing account role.',
            );
          }
        }

        // Only editable profile fields are updated.

        final updateData = <String, dynamic>{
          ...safeExtra,
          'email': email.trim(),
          'fullName': fullName.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        // Initialize UID only if missing.

        final oldUid = oldData['uid']?.toString();

        if (oldUid == null || oldUid.isEmpty) {
          updateData['uid'] = uid;
        } else if (oldUid != uid) {
          throw StateError(
            'Stored profile UID does not match authenticated UID.',
          );
        }

        // Initialize role only if missing.

        if (oldRole == null || oldRole.isEmpty) {
          updateData['role'] = selectedRole;
        }

        // Initialize verification status only if missing.

        if (oldStatus == null || oldStatus.isEmpty) {
          final effectiveRole = oldRole ?? selectedRole;

          updateData['verificationStatus'] =
          effectiveRole == 'pet_owner'
              ? 'approved'
              : 'pending';
        }

        debugPrint('PROFILE DOCUMENT EXISTS: true');
        debugPrint(
          'PROFILE UPDATE KEYS: ${updateData.keys.toList()}',
        );

        // UPDATE EXISTING DOCUMENT

        await ref.update(updateData);

        debugPrint(
          '========== PROFILE UPDATE SUCCESS ==========',
        );
      }

      _error = null;

      debugPrint(
        'ROLE PROFILE SAVED SUCCESSFULLY: $uid',
      );
    } catch (e, stackTrace) {
      _error = e.toString();

      debugPrint(
        '========== ROLE PROFILE SAVE FAILED ==========',
      );

      debugPrint('ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  // =========================================
  // ADMIN VERIFICATION
  // =========================================

  Future<void> updateVerification({
    required String uid,
    required String status,
  }) async {
    if (!const [
      'approved',
      'rejected',
      'pending',
    ].contains(status)) {
      throw ArgumentError(
        'Invalid verification status.',
      );
    }

    if (uid.trim().isEmpty) {
      throw ArgumentError('User UID is required.');
    }

    try {
      final updateData = <String, dynamic>{
        'verificationStatus': status,
        'verifiedAt': status == 'approved'
            ? FieldValue.serverTimestamp()
            : FieldValue.delete(),
      };

      await _db.collection('users').doc(uid).update(
        updateData,
      );

      _error = null;

      debugPrint(
        'VERIFICATION UPDATED: $uid => $status',
      );

      notifyListeners();
    } catch (e, stackTrace) {
      _error = e.toString();

      debugPrint('VERIFICATION UPDATE ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      notifyListeners();
      rethrow;
    }
  }
}
