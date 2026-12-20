
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:pet_vision/cloudinary_service.dart';
import 'package:pet_vision/screens/consultation/consultation_screens.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/shared/role_widgets.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class VeterinarianDashboard extends StatefulWidget {
  final User user;
  final Map<String, dynamic> profile;

  const VeterinarianDashboard({
    super.key,
    required this.user,
    required this.profile,
  });

  @override
  State<VeterinarianDashboard> createState() =>
      _VeterinarianDashboardState();
}

class _VeterinarianDashboardState
    extends State<VeterinarianDashboard>
    with WidgetsBindingObserver {

  DocumentReference<Map<String, dynamic>> get _ref =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid);

  String get _verificationStatus =>
      (widget.profile['verificationStatus'] ?? 'pending')
          .toString()
          .trim()
          .toLowerCase();

  bool get _approved => _verificationStatus == 'approved';

  // =========================================
  // PRESENCE
  // =========================================

  Future<void> _presence(bool online) async {
    try {
      await _ref.set({
        'isOnline': online,
        'lastActive': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Presence update failed: $e');
    }
  }

  // =========================================
  // PUBLIC VETERINARIAN PROFILE SYNC
  // =========================================

  Future<void> _syncPublicVetProfile({
    String? photoUrl,
  }) async {
    try {
      final uid = widget.user.uid;

      // Always get the latest verification status.
      final userSnapshot = await _ref.get();

      if (!userSnapshot.exists) {
        throw Exception('Veterinarian user profile not found.');
      }

      final latestProfile = userSnapshot.data() ?? {};

      final status = (latestProfile['verificationStatus'] ??
          widget.profile['verificationStatus'] ??
          'pending')
          .toString()
          .trim()
          .toLowerCase();

      final publicData = <String, dynamic>{
        'userId': uid,
        'role': 'veterinarian',
        'fullName': latestProfile['fullName'] ??
            widget.profile['fullName'] ??
            'Veterinarian',
        'clinicName': latestProfile['clinicName'] ??
            widget.profile['clinicName'] ??
            'Veterinary Clinic',
        'qualification': latestProfile['qualification'] ??
            widget.profile['qualification'] ??
            'Not provided',
        'experience': (latestProfile['experience'] ??
            widget.profile['experience'] ??
            '')
            .toString(),
        'city': latestProfile['city'] ??
            widget.profile['city'] ??
            '',
        'photoUrl': photoUrl ??
            latestProfile['photoUrl'] ??
            widget.profile['photoUrl'] ??
            '',
        'available': true,
        'verificationStatus': status,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      for (final field in [
        'latitude',
        'longitude',
        'rating',
        'reviewCount',
        'slotWindows',
      ]) {
        final value =
            latestProfile[field] ?? widget.profile[field];

        if (value != null) {
          publicData[field] = value;
        }
      }

      await FirebaseFirestore.instance
          .collection('providerServices')
          .doc(uid)
          .set(publicData, SetOptions(merge: true));

      debugPrint('Veterinarian public profile synced.');
    } catch (e, stack) {
      debugPrint('Public veterinarian profile sync failed: $e');
      debugPrintStack(stackTrace: stack);
    }
  }

  // =========================================
  // INIT
  // =========================================

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _presence(true);
    _syncPublicVetProfile();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _presence(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _presence(state == AppLifecycleState.resumed);
  }

  // =========================================
  // UPDATE PROFILE PHOTO
  // =========================================

  Future<void> _updatePhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );

      if (file == null || !mounted) return;

      final url = await CloudinaryService.uploadImage(
        await file.readAsBytes(),
        'vet_${widget.user.uid}.jpg',
      );

      await _ref.set({
        'photoUrl': url,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _syncPublicVetProfile(photoUrl: url);

      if (mounted) {
        pvSnack(context, 'Profile photo updated successfully.');
      }
    } catch (e) {
      if (mounted) {
        pvSnack(context, 'Could not update photo: $e');
      }
    }
  }

  // =========================================
  // PROFESSIONAL PROFILE
  // =========================================

  Widget _professionalProfile(
      Map<String, dynamic> profile,
      bool approved,
      ) {
    return Column(
      children: [
        InfoCard(
          items: {
            'Name': profile['fullName'] ?? '',
            'Clinic': profile['clinicName'] ?? 'Not provided',
            'City / Area': profile['city'] ?? 'Not provided',
            'Qualification':
            profile['qualification'] ?? 'Not provided',
            'Experience':
            profile['experience']?.toString() ?? 'Not provided',
            'Verification':
            approved ? 'Verified' : 'Pending admin verification',
          },
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.photo_camera_outlined,
              color: pvPurple,
            ),
            title: const Text('Update profile photo'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _updatePhoto,
          ),
        ),
      ],
    );
  }

  // =========================================
  // DASHBOARD
  // =========================================

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final profile = widget.profile;

    return RoleScaffold(
      title: 'Veterinarian Portal',
      subtitle: 'Welcome, ${profile['fullName'] ?? 'Doctor'}',
      icon: Icons.medical_services_outlined,
      destinations: const [
        'Appointments',
        'Patient Records',
        'My Profile',
      ],
      children: [
        VerificationBanner(
          approved: _approved,
          role: 'Veterinarian',
        ),

        const SectionTitle('Appointment requests'),

        _AppointmentManager(
          userId: user.uid,
          veterinarian: true,
          enabled: _approved,
        ),

        const SectionTitle('Recent patient medical records'),

        _VeterinarianMedicalRecords(
          veterinarianId: user.uid,
        ),

        const SectionTitle('Professional profile'),

        _professionalProfile(profile, _approved),
      ],
    );
  }
}

// ==================================================
// APPOINTMENT MANAGER
// ==================================================

class _AppointmentManager extends StatelessWidget {
  final String userId;
  final bool veterinarian;
  final bool enabled;

  const _AppointmentManager({
    required this.userId,
    required this.veterinarian,
    required this.enabled,
  });

  Query<Map<String, dynamic>> _appointmentQuery() {
    final collection = FirebaseFirestore.instance
        .collection('appointments');

    if (veterinarian) {
      return collection.where(
        Filter.or(
          Filter('veterinarianId', isEqualTo: userId),
          Filter('vetId', isEqualTo: userId),
        ),
      );
    }

    return collection.where('ownerId', isEqualTo: userId);
  }

  @override
  Widget build(BuildContext context) {
    if (!enabled && veterinarian) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.lock_outline),
          title: Text('Appointments are currently unavailable.'),
          subtitle: Text(
            'Your veterinarian profile needs admin approval.',
          ),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _appointmentQuery().snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Card(
            child: ListTile(
              leading: const Icon(
                Icons.error_outline,
                color: Colors.red,
              ),
              title: const Text('Unable to load appointments'),
              subtitle: Text(snap.error.toString()),
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final docs = snap.data!.docs.toList()
          ..sort((a, b) {
            final dateA =
                tsToDate(a.data()['createdAt']) ?? DateTime(2000);
            final dateB =
                tsToDate(b.data()['createdAt']) ?? DateTime(2000);

            return dateB.compareTo(dateA);
          });

        if (docs.isEmpty) {
          return const Card(
            child: ListTile(
              leading: Icon(Icons.calendar_today),
              title: Text('No appointment requests yet.'),
              subtitle: Text(
                'New appointment requests will appear here.',
              ),
            ),
          );
        }

        final pending = docs
            .where((d) => d.data()['status'] == 'pending')
            .length;

        final accepted = docs
            .where((d) => d.data()['status'] == 'accepted')
            .length;

        final completed = docs
            .where((d) => d.data()['status'] == 'completed')
            .length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StatusCount(label: 'Total', count: docs.length),
                _StatusCount(label: 'Pending', count: pending),
                _StatusCount(label: 'Accepted', count: accepted),
                _StatusCount(label: 'Completed', count: completed),
              ],
            ),
            const SizedBox(height: 12),
            ...docs.map((d) {
              final x = d.data();
              final status =
              (x['status'] ?? 'pending').toString();

              final date = tsToDate(x['appointmentDate']);

              final when = date == null
                  ? ''
                  : '\n${fmtDateShort(date)} • '
                  '${x['timeSlot'] ?? fmtClock(date)}';

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CircleAvatar(
                    backgroundColor: pvLavender,
                    child: const Icon(
                      Icons.pets,
                      color: pvPurple,
                    ),
                  ),
                  title: Text(
                    '${x['petName'] ?? 'Pet'} • '
                        '${x['ownerName'] ?? 'Pet Owner'}',
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${x['reason'] ?? 'Consultation'}'
                          '$when\nStatus: ${status.toUpperCase()}',
                    ),
                  ),
                  isThreeLine: true,
                  onTap: status == 'accepted' ||
                      status == 'completed'
                      ? () => openConsultationChat(context, d.id)
                      : null,
                  trailing: veterinarian
                      ? PopupMenuButton<String>(
                    onSelected: (value) async {
                      await _handleAction(
                        context,
                        d,
                        value,
                      );
                    },
                    itemBuilder: (context) => [
                      if (status == 'pending') ...[
                        const PopupMenuItem(
                          value: 'accepted',
                          child: Text('Accept appointment'),
                        ),
                        const PopupMenuItem(
                          value: 'rejected',
                          child: Text('Reject appointment'),
                        ),
                      ],
                      if (status == 'accepted') ...[
                        const PopupMenuItem(
                          value: 'completed',
                          child: Text('Mark completed'),
                        ),
                        const PopupMenuItem(
                          value: 'chat',
                          child: Text('Open consultation chat'),
                        ),
                        const PopupMenuItem(
                          value: 'consultation',
                          child: Text(
                            'Add diagnosis / prescription',
                          ),
                        ),
                      ],
                      if (status == 'completed') ...[
                        const PopupMenuItem(
                          value: 'chat',
                          child: Text('Open consultation chat'),
                        ),
                        const PopupMenuItem(
                          value: 'view',
                          child: Text('Consultation details'),
                        ),
                      ],
                    ],
                  )
                      : null,
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Future<void> _handleAction(
      BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      String value,
      ) async {
    try {
      if (value == 'chat') {
        openConsultationChat(context, doc.id);
        return;
      }

      if (value == 'consultation') {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PrescriptionScreen(
              appointmentId: doc.id,
              editable: true,
            ),
          ),
        );
        return;
      }

      if (value == 'view') {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ConsultationDetailsScreen(
              appointmentId: doc.id,
            ),
          ),
        );
        return;
      }

      final update = <String, dynamic>{
        'status': value,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (value == 'accepted') {
        update['acceptedAt'] = FieldValue.serverTimestamp();
      }

      if (value == 'rejected') {
        update['rejectedAt'] = FieldValue.serverTimestamp();
      }

      if (value == 'completed') {
        update['completedAt'] = FieldValue.serverTimestamp();
      }

      await doc.reference.update(update);

      if (context.mounted) {
        pvSnack(
          context,
          'Appointment $value successfully.',
        );
      }
    } catch (e) {
      if (context.mounted) {
        pvSnack(
          context,
          'Could not update appointment: $e',
        );
      }
    }
  }
}

// ==================================================
// STATUS COUNTS
// ==================================================

class _StatusCount extends StatelessWidget {
  final String label;
  final int count;

  const _StatusCount({
    required this.label,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: const Icon(
        Icons.circle,
        size: 10,
        color: pvPurple,
      ),
      label: Text('$label: $count'),
    );
  }
}

// ==================================================
// VETERINARIAN MEDICAL RECORDS
// ==================================================

class _VeterinarianMedicalRecords extends StatelessWidget {
  final String veterinarianId;

  const _VeterinarianMedicalRecords({
    required this.veterinarianId,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('medicalRecords')
          .where(
        'veterinarianId',
        isEqualTo: veterinarianId,
      )
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Card(
            child: ListTile(
              leading: const Icon(
                Icons.lock_outline,
                color: Colors.red,
              ),
              title: const Text(
                'Unable to load patient medical records.',
              ),
              subtitle: Text(snap.error.toString()),
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final docs = snap.data!.docs.toList()
          ..sort((a, b) {
            final dateA =
                tsToDate(a.data()['createdAt']) ?? DateTime(2000);
            final dateB =
                tsToDate(b.data()['createdAt']) ?? DateTime(2000);

            return dateB.compareTo(dateA);
          });

        if (docs.isEmpty) {
          return const Card(
            child: ListTile(
              leading: Icon(Icons.folder_open),
              title: Text('No consultation records yet.'),
            ),
          );
        }

        return Column(
          children: docs.map((d) {
            final x = d.data();

            return Card(
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.medical_information_outlined),
                ),
                title: Text(
                  '${x['petName'] ?? 'Pet'} • '
                      '${x['diagnosis'] ?? 'Consultation'}',
                ),
                subtitle: Text(
                  '${x['treatment'] ?? ''}\n'
                      'Prescription: '
                      '${x['prescription'] ?? 'Not provided'}',
                ),
                isThreeLine: true,
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
