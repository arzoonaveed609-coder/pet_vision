
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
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

  // PRESENCE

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

  // PUBLIC VETERINARIAN PROFILE SYNC

  Future<void> _syncPublicVetProfile({String? photoUrl}) async {
    try {
      final uid = widget.user.uid;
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

  // UPDATE PROFILE PHOTO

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

  // PROFESSIONAL PROFILE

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
            title: const Text('Profile photo'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _updatePhoto,
          ),
        ),
      ],
    );
  }

  // DASHBOARD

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

        const SectionTitle('Manage Available Slots'),

        _VetSlotManager(
          veterinarianId: user.uid,
          enabled: _approved,
        ),

        const SizedBox(height: 12),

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
    final collection =
    FirebaseFirestore.instance.collection('appointments');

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

        final pending =
            docs.where((d) => d.data()['status'] == 'pending').length;
        final accepted =
            docs.where((d) => d.data()['status'] == 'accepted').length;
        final completed =
            docs.where((d) => d.data()['status'] == 'completed').length;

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
                  onTap: status == 'accepted' || status == 'completed'
                      ? () => openConsultationChat(context, d.id)
                      : null,
                  trailing: veterinarian
                      ? PopupMenuButton<String>(
                    onSelected: (value) async {
                      await _handleAction(context, d, value);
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
        pvSnack(context, 'Appointment $value successfully.');
      }
    } catch (e) {
      if (context.mounted) {
        pvSnack(context, 'Could not update appointment: $e');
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

// ==================================================
// VETERINARIAN AVAILABLE SLOT MANAGER
// ==================================================

class _VetSlotManager extends StatefulWidget {
  final String veterinarianId;
  final bool enabled;

  const _VetSlotManager({
    required this.veterinarianId,
    required this.enabled,
  });

  @override
  State<_VetSlotManager> createState() => _VetSlotManagerState();
}

class _VetSlotManagerState extends State<_VetSlotManager> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  DateTime _selectedDate = DateTime.now();
  bool _saving = false;

  CollectionReference<Map<String, dynamic>> get _slots =>
      _firestore.collection('vetSlots');

  String _dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  String _slotDocumentId(DateTime date, TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');

    return '${widget.veterinarianId}_'
        '${_dateKey(date)}_${hour}${minute}';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour;
    final minute = date.minute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();

    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Select appointment date',
    );

    if (selected != null && mounted) {
      setState(() {
        _selectedDate = DateTime(
          selected.year,
          selected.month,
          selected.day,
        );
      });
    }
  }
  Future<void> _addSlot() async {
    if (!widget.enabled || _saving) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'Select available appointment time',
    );

    if (selectedTime == null || !mounted) return;

    final slotDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    if (!slotDateTime.isAfter(DateTime.now())) {
      pvSnack(
        context,
        'Please select a future appointment time.',
      );
      return;
    }

    setState(() => _saving = true);

    try {
      // =========================================
      // 1. CHECK LOGIN
      // =========================================

      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        throw Exception('Please login again.');
      }

      // =========================================
      // 2. CHECK VETERINARIAN ID
      // =========================================

      if (currentUser.uid != widget.veterinarianId) {
        throw Exception(
          'Your veterinarian account does not match.',
        );
      }

      // =========================================
      // 3. CHECK USER ROLE AND APPROVAL
      // =========================================

      final userDoc = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .get();

      if (!userDoc.exists) {
        throw Exception('User profile not found.');
      }

      final userData = userDoc.data() ?? {};

      final role = (userData['role'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      final verificationStatus =
      (userData['verificationStatus'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      if (role != 'veterinarian') {
        throw Exception(
          'Your account role is not veterinarian.',
        );
      }

      if (verificationStatus != 'approved') {
        throw Exception(
          'Your veterinarian account is not approved.',
        );
      }

      // =========================================
      // 4. GENERATE SLOT DOCUMENT ID
      // =========================================

      final slotId = _slotDocumentId(
        _selectedDate,
        selectedTime,
      );

      final slotRef = _slots.doc(slotId);

      // =========================================
      // 5. CREATE SLOT USING TRANSACTION
      // =========================================

      await _firestore.runTransaction((transaction) async {
        final existing = await transaction.get(slotRef);

        if (existing.exists) {
          throw Exception(
            'This appointment time already exists.',
          );
        }

        transaction.set(slotRef, {
          'veterinarianId': currentUser.uid,
          'dateKey': _dateKey(_selectedDate),
          'slotTime': Timestamp.fromDate(slotDateTime),
          'timeSlot': _formatTime(slotDateTime),
          'status': 'available',
          'bookedBy': null,
          'appointmentId': null,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      // =========================================
      // 6. SUCCESS MESSAGE
      // =========================================

      if (mounted) {
        pvSnack(
          context,
          'Appointment slot added successfully.',
        );
      }
    } catch (e) {
      // =========================================
      // 7. ERROR MESSAGE
      // =========================================

      if (mounted) {
        pvSnack(
          context,
          'Could not add slot: '
              '${e.toString().replaceFirst('Exception: ', '')}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
  Future<void> _deleteSlot(
      BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) async {
    final data = doc.data();

    if (data['status'] != 'available') {
      pvSnack(
        context,
        'Booked appointments cannot be deleted.',
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove available slot?'),
        content: const Text(
          'This appointment time will no longer be available to pet owners.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;

    try {
      await _firestore.runTransaction((transaction) async {
        final latest = await transaction.get(doc.reference);
        final latestData = latest.data();

        if (!latest.exists ||
            latestData?['status'] != 'available' ||
            latestData?['veterinarianId'] !=
                widget.veterinarianId) {
          throw Exception(
            'This slot is no longer available for deletion.',
          );
        }

        transaction.delete(doc.reference);
      });

      if (context.mounted) {
        pvSnack(context, 'Slot removed successfully.');
      }
    } catch (e) {
      if (context.mounted) {
        pvSnack(context, 'Could not remove slot: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.lock_outline),
          title: Text('Slot management is locked.'),
          subtitle: Text(
            'Your veterinarian profile needs admin approval first.',
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.calendar_month,
                      color: pvPurple,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Publish your appointment availability',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _selectDate,
                  icon: const Icon(Icons.event),
                  label: Text(
                    '${_selectedDate.day.toString().padLeft(2, '0')}/'
                        '${_selectedDate.month.toString().padLeft(2, '0')}/'
                        '${_selectedDate.year}',
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _addSlot,
                    icon: _saving
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                        : const Icon(Icons.add_alarm),
                    label: Text(
                      _saving
                          ? 'Adding slot...'
                          : 'Add Individual Time Slot',
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Select a date and add each available time individually.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Your Published Appointment Slots',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _slots
              .where(
            'veterinarianId',
            isEqualTo: widget.veterinarianId,
          )
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                  ),
                  title: const Text('Unable to load slots'),
                  subtitle: Text(snapshot.error.toString()),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final docs = snapshot.data!.docs.where((doc) {
              return doc.data()['slotTime'] is Timestamp;
            }).toList();

            docs.sort((a, b) {
              final dateA =
              (a.data()['slotTime'] as Timestamp).toDate();
              final dateB =
              (b.data()['slotTime'] as Timestamp).toDate();

              return dateA.compareTo(dateB);
            });

            if (docs.isEmpty) {
              return const Card(
                child: ListTile(
                  leading: Icon(Icons.event_busy),
                  title: Text(
                    'No appointment slots published yet.',
                  ),
                  subtitle: Text(
                    'Add your first available appointment time above.',
                  ),
                ),
              );
            }

            return Column(
              children: docs.map((doc) {
                final data = doc.data();
                final date =
                (data['slotTime'] as Timestamp).toDate();

                final status =
                (data['status'] ?? 'available').toString();

                final isAvailable = status == 'available';

                final dateText =
                    '${date.day.toString().padLeft(2, '0')}/'
                    '${date.month.toString().padLeft(2, '0')}/'
                    '${date.year}';

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isAvailable
                          ? pvLavender
                          : Colors.orange.shade100,
                      child: Icon(
                        isAvailable
                            ? Icons.access_time
                            : Icons.event_available,
                        color: isAvailable
                            ? pvPurple
                            : Colors.orange.shade800,
                      ),
                    ),
                    title: Text(
                      data['timeSlot']?.toString() ??
                          _formatTime(date),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '$dateText\n'
                          'Status: ${status.toUpperCase()}',
                    ),
                    isThreeLine: true,
                    trailing: isAvailable
                        ? IconButton(
                      tooltip: 'Remove slot',
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                      onPressed: () =>
                          _deleteSlot(context, doc),
                    )
                        : const Chip(
                      label: Text('Booked'),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
