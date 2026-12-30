import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:pet_vision/cloudinary_service.dart';
import 'package:pet_vision/screens/consultation/consultation_screens.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/shared/role_widgets.dart';
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:pet_vision/models/vaccination_model.dart';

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

class _VeterinarianDashboardState extends State<VeterinarianDashboard>
    with WidgetsBindingObserver {
  DocumentReference<Map<String, dynamic>> get _ref =>
      FirebaseFirestore.instance.collection('users').doc(widget.user.uid);

  String get _verificationStatus =>
      (widget.profile['verificationStatus'] ?? 'pending')
          .toString()
          .trim()
          .toLowerCase();

  bool get _approved => _verificationStatus == 'approved';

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
        'experience':
        (latestProfile['experience'] ?? widget.profile['experience'] ?? '')
            .toString(),
        'city': latestProfile['city'] ?? widget.profile['city'] ?? '',
        'area': latestProfile['area'] ?? widget.profile['area'] ?? '',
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
        final value = latestProfile[field] ?? widget.profile[field];
        if (value != null) publicData[field] = value;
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

  void _openManageSlots() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _VetManageSlotsScreen(
          veterinarianId: widget.user.uid,
          enabled: _approved,
        ),
      ),
    );
  }

  Widget _profileDetail(String label, dynamic value) {
    final displayValue =
    value == null || value.toString().trim().isEmpty
        ? 'Not provided'
        : value.toString();

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            displayValue,
            style: const TextStyle(
              color: pvInk,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _professionalProfile(
      Map<String, dynamic> profile,
      bool approved,
      ) {
    final photoUrl = (profile['photoUrl'] ?? '').toString().trim();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.badge_outlined, color: pvPurple, size: 21),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Professional Profile',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: pvInk,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _profileDetail('Full Name', profile['fullName']),
                      _profileDetail('Clinic Name', profile['clinicName']),
                      _profileDetail('City', profile['city']),
                      _profileDetail('Area', profile['area']),
                      _profileDetail(
                        'Qualification',
                        profile['qualification'],
                      ),
                      _profileDetail(
                        'Experience',
                        profile['experience'] == null ||
                            profile['experience'].toString().isEmpty
                            ? 'Not provided'
                            : '${profile['experience']} years',
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            approved
                                ? Icons.verified
                                : Icons.pending_outlined,
                            size: 17,
                            color: approved ? Colors.green : Colors.orange,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              approved
                                  ? 'Verified Veterinarian'
                                  : 'Pending Admin Verification',
                              style: TextStyle(
                                color: approved
                                    ? Colors.green.shade700
                                    : Colors.orange.shade800,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 47,
                          backgroundColor: pvLavender,
                          backgroundImage: photoUrl.isNotEmpty
                              ? NetworkImage(photoUrl)
                              : null,
                          child: photoUrl.isEmpty
                              ? const Icon(
                            Icons.person,
                            size: 48,
                            color: pvPurple,
                          )
                              : null,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Material(
                            color: pvPurple,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _updatePhoto,
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(
                                  Icons.camera_alt_outlined,
                                  color: Colors.white,
                                  size: 17,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _updatePhoto,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Change Photo',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final profile = widget.profile;
    final approved = _approved;

    return RoleScaffold(
      title: 'Veterinarian Portal',
      subtitle: 'Smart Care. Healthy Paws.',
      icon: Icons.medical_services_outlined,
      showWelcomeHeader: false,
      destinations: const [
        'Appointments',
        'Patient Records',
        'My Profile',
      ],
      children: [
        const SizedBox(height: 8),
        _professionalProfile(profile, approved),
        const SizedBox(height: 16),
        _VetAppointmentStatusGrid(
          veterinarianId: user.uid,
          enabled: approved,
          onManageSlots: _openManageSlots,
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

// =====================================================
// APPOINTMENT STATUS GRID
// =====================================================

class _VetAppointmentStatusGrid extends StatelessWidget {
  final String veterinarianId;
  final bool enabled;
  final VoidCallback onManageSlots;

  const _VetAppointmentStatusGrid({
    required this.veterinarianId,
    required this.enabled,
    required this.onManageSlots,
  });

  Query<Map<String, dynamic>> get _query {
    return FirebaseFirestore.instance
        .collection('appointments')
        .where(
      Filter.or(
        Filter('veterinarianId', isEqualTo: veterinarianId),
        Filter('vetId', isEqualTo: veterinarianId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.lock_outline, color: Colors.orange),
          title: Text('Appointment requests are locked.'),
          subtitle: Text(
            'Your veterinarian profile needs admin approval.',
          ),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.error_outline, color: Colors.red),
              title: const Text('Unable to load appointment counts'),
              subtitle: Text(snapshot.error.toString()),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        int count(String status) {
          return docs.where((doc) {
            return (doc.data()['status'] ?? '')
                .toString()
                .trim()
                .toLowerCase() ==
                status;
          }).length;
        }

        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.65,
          children: [
            _VetStatusCard(
              title: 'Total Requests',
              count: docs.length,
              icon: Icons.calendar_month_outlined,
              color: pvPurple,
              onTap: () => _openStatus(context, 'all'),
            ),
            _VetStatusCard(
              title: 'Pending Requests',
              count: count('pending'),
              icon: Icons.pending_actions,
              color: Colors.orange,
              onTap: () => _openStatus(context, 'pending'),
            ),
            _VetStatusCard(
              title: 'Accepted Requests',
              count: count('accepted'),
              icon: Icons.check_circle_outline,
              color: Colors.green,
              onTap: () => _openStatus(context, 'accepted'),
            ),
            _VetStatusCard(
              title: 'Completed Requests',
              count: count('completed'),
              icon: Icons.task_alt,
              color: pvPurple,
              onTap: () => _openStatus(context, 'completed'),
            ),
            _VetStatusCard(
              title: 'Rejected Requests',
              count: count('rejected'),
              icon: Icons.cancel_outlined,
              color: Colors.red,
              onTap: () => _openStatus(context, 'rejected'),
            ),
            _VetManageSlotsCard(onTap: onManageSlots),
          ],
        );
      },
    );
  }

  void _openStatus(BuildContext context, String status) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _VetAppointmentStatusScreen(
          veterinarianId: veterinarianId,
          status: status,
        ),
      ),
    );
  }
}

// =====================================================
// APPOINTMENT STATUS CARD
// =====================================================

class _VetStatusCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _VetStatusCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: color.withOpacity(0.12),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// MANAGE SLOTS DASHBOARD CARD
// =====================================================

class _VetManageSlotsCard extends StatelessWidget {
  final VoidCallback onTap;

  const _VetManageSlotsCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: pvLavender,
                child: Icon(
                  Icons.calendar_month,
                  color: pvPurple,
                  size: 21,
                ),
              ),
              SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.arrow_forward, color: pvPurple, size: 19),
                    SizedBox(height: 4),
                    Text(
                      'Manage Slots',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// APPOINTMENT STATUS SCREEN
// =====================================================

class _VetAppointmentStatusScreen extends StatelessWidget {
  final String veterinarianId;
  final String status;

  const _VetAppointmentStatusScreen({
    required this.veterinarianId,
    required this.status,
  });

  String get _title {
    switch (status) {
      case 'all':
        return 'Total Requests';
      case 'pending':
        return 'Pending Requests';
      case 'accepted':
        return 'Accepted Requests';
      case 'rejected':
        return 'Rejected Requests';
      case 'completed':
        return 'Completed Requests';
      default:
        return 'Appointments';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _AppointmentManager(
            userId: veterinarianId,
            veterinarian: true,
            enabled: true,
            initialStatus: status == 'all' ? null : status,
            showSummary: false,
          ),
        ],
      ),
    );
  }
}

// =====================================================
// MANAGE AVAILABLE SLOTS SCREEN
// =====================================================

class _VetManageSlotsScreen extends StatelessWidget {
  final String veterinarianId;
  final bool enabled;

  const _VetManageSlotsScreen({
    required this.veterinarianId,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _VetSlotManager(
            veterinarianId: veterinarianId,
            enabled: enabled,
          ),
        ],
      ),
    );
  }
}

// =====================================================
// APPOINTMENT MANAGER
// =====================================================

class _AppointmentManager extends StatefulWidget {
  final String userId;
  final bool veterinarian;
  final bool enabled;
  final String? initialStatus;
  final bool showSummary;

  const _AppointmentManager({
    required this.userId,
    required this.veterinarian,
    required this.enabled,
    this.initialStatus,
    this.showSummary = true,
  });

  @override
  State<_AppointmentManager> createState() =>
      _AppointmentManagerState();
}

class _AppointmentManagerState extends State<_AppointmentManager> {
  Timer? _statusRefreshTimer;

  @override
  void initState() {
    super.initState();

    // Refresh displayed appointment status when scheduled end time passes.
    _statusRefreshTimer = Timer.periodic(
      const Duration(seconds: 30),
          (_) {
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  @override
  void dispose() {
    _statusRefreshTimer?.cancel();
    super.dispose();
  }

  Query<Map<String, dynamic>> _appointmentQuery() {
    final collection =
    FirebaseFirestore.instance.collection('appointments');

    if (widget.veterinarian) {
      return collection.where(
        Filter.or(
          Filter('veterinarianId', isEqualTo: widget.userId),
          Filter('vetId', isEqualTo: widget.userId),
        ),
      );
    }

    return collection.where('ownerId', isEqualTo: widget.userId);
  }

  DateTime? _getDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  bool _isAcceptedWithoutConsultation(Map<String, dynamic> data) {
    final rawStatus =
    (data['status'] ?? '').toString().trim().toLowerCase();

    if (rawStatus != 'accepted') return false;

    final endTime = _getDate(data['endTime']);

    if (endTime == null) return false;

    return DateTime.now().isAfter(endTime);
  }

  String _displayAppointmentStatus(Map<String, dynamic> data) {
    if (_isAcceptedWithoutConsultation(data)) {
      return 'ACCEPTED — NO CONSULTATION';
    }

    return (data['status'] ?? 'pending')
        .toString()
        .trim()
        .toUpperCase();
  }

  String _firstAvailable(
      Map<String, dynamic> data,
      List<String> fields, {
        String fallback = '',
      }) {
    for (final field in fields) {
      final value = data[field];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }
    return fallback;
  }

  Widget _requestDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not provided' : value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: pvInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalRequestCard(
      BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final x = doc.data();

    final ownerName = _firstAvailable(
      x,
      ['ownerName', 'petOwnerName', 'userName', 'fullName'],
      fallback: 'Pet Owner',
    );

    final ownerEmail = _firstAvailable(
      x,
      ['ownerEmail', 'petOwnerEmail', 'email', 'userEmail'],
      fallback: 'Email not available',
    );

    final petName = _firstAvailable(
      x,
      ['petName'],
      fallback: 'Pet',
    );

    final requestType = _firstAvailable(
      x,
      ['reason', 'appointmentType', 'requestType', 'type'],
      fallback: 'Checkup',
    );

    final noConsultation = _isAcceptedWithoutConsultation(x);
    final status = _displayAppointmentStatus(x);

    final date = tsToDate(x['appointmentDate']);

    final dateText = date == null
        ? 'Not provided'
        : fmtDateShort(date);

    final timeText = _firstAvailable(
      x,
      ['timeRange', 'timeSlot'],
      fallback: date == null ? 'Not provided' : fmtClock(date),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: pvLavender,
                  child: Icon(Icons.pets, color: pvPurple),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ownerName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: pvInk,
                    ),
                  ),
                ),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: noConsultation
                          ? Colors.orange.shade100
                          : pvLavender,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: noConsultation
                            ? Colors.deepOrange.shade800
                            : pvPurple,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            _requestDetail('Email', ownerEmail),
            _requestDetail('Pet Name', petName),
            _requestDetail('Request', requestType),
            _requestDetail('Date', dateText),
            _requestDetail('Time', timeText),
            if (noConsultation) ...[
              const SizedBox(height: 5),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: Colors.orange.withOpacity(0.25),
                  ),
                ),
                child: Text(
                  'The veterinarian accepted the appointment, '
                      'but no consultation occurred.',
                  style: TextStyle(
                    color: Colors.deepOrange.shade800,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled && widget.veterinarian) {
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
              leading: const Icon(Icons.error_outline, color: Colors.red),
              title: const Text('Unable to load appointments'),
              subtitle: Text(snap.error.toString()),
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        // Filter using original Firestore status, not display status.
        final docs = snap.data!.docs.where((doc) {
          if (widget.initialStatus == null) return true;

          return (doc.data()['status'] ?? '')
              .toString()
              .trim()
              .toLowerCase() ==
              widget.initialStatus!.toLowerCase();
        }).toList()
          ..sort((a, b) {
            final dateA =
                tsToDate(a.data()['createdAt']) ?? DateTime(2000);
            final dateB =
                tsToDate(b.data()['createdAt']) ?? DateTime(2000);
            return dateB.compareTo(dateA);
          });

        if (docs.isEmpty) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_today),
              title: Text(
                widget.initialStatus == null
                    ? 'No appointment requests yet.'
                    : 'No ${widget.initialStatus!.toUpperCase()} appointments.',
              ),
              subtitle: const Text(
                'Appointments will appear here when available.',
              ),
            ),
          );
        }

        int count(String status) {
          return docs.where((d) {
            return (d.data()['status'] ?? '')
                .toString()
                .trim()
                .toLowerCase() ==
                status;
          }).length;
        }

        final pending = count('pending');
        final accepted = count('accepted');
        final rejected = count('rejected');
        final completed = count('completed');

        // Total Requests screen: read-only cards, without action menu.
        final isTotalRequests =
            widget.veterinarian && widget.initialStatus == null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showSummary) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatusCount(label: 'Total', count: docs.length),
                  _StatusCount(label: 'Pending', count: pending),
                  _StatusCount(label: 'Accepted', count: accepted),
                  _StatusCount(label: 'Rejected', count: rejected),
                  _StatusCount(label: 'Completed', count: completed),
                ],
              ),
              const SizedBox(height: 12),
            ],
            ...docs.map((d) {
              final x = d.data();

              final rawStatus = (x['status'] ?? 'pending')
                  .toString()
                  .trim()
                  .toLowerCase();

              final noConsultation =
              _isAcceptedWithoutConsultation(x);

              final displayStatus =
              _displayAppointmentStatus(x);

              final date = tsToDate(x['appointmentDate']);

              final when = date == null
                  ? ''
                  : '\n${fmtDateShort(date)} • '
                  '${x['timeSlot'] ?? fmtClock(date)}';

              if (isTotalRequests) {
                return _totalRequestCard(context, d);
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: const CircleAvatar(
                    backgroundColor: pvLavender,
                    child: Icon(Icons.pets, color: pvPurple),
                  ),
                  title: Text(
                    '${x['petName'] ?? 'Pet'} • '
                        '${x['ownerName'] ?? 'Pet Owner'}',
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${x['reason'] ?? 'Consultation'}'
                              '$when\nStatus: $displayStatus',
                        ),
                        if (noConsultation) ...[
                          const SizedBox(height: 5),
                          Text(
                            'The veterinarian accepted the appointment, '
                                'but no consultation occurred.',
                            style: TextStyle(
                              color: Colors.deepOrange.shade800,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  isThreeLine: true,
                  onTap: rawStatus == 'accepted' ||
                      rawStatus == 'completed'
                      ? () => openConsultationChat(context, d.id)
                      : null,
                  trailing: widget.veterinarian
                      ? PopupMenuButton<String>(
                    onSelected: (value) async {
                      await _handleAction(context, d, value);
                    },
                    itemBuilder: (context) => [
                      if (rawStatus == 'pending') ...[
                        const PopupMenuItem(
                          value: 'accepted',
                          child: Text('Accept appointment'),
                        ),
                        const PopupMenuItem(
                          value: 'rejected',
                          child: Text('Reject appointment'),
                        ),
                      ],
                      if (rawStatus == 'accepted') ...[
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
                        const PopupMenuItem(
                          value: 'vaccination',
                          child: Row(
                            children: [
                              Icon(
                                Icons.vaccines_outlined,
                                color: Colors.deepPurple,
                              ),
                              SizedBox(width: 10),
                              Text('Add Vaccination'),
                            ],
                          ),
                        ),
                      ],
                      if (rawStatus == 'completed') ...[
                        const PopupMenuItem(
                          value: 'chat',
                          child: Text('Open consultation chat'),
                        ),
                        const PopupMenuItem(
                          value: 'view',
                          child: Text('Consultation details'),
                        ),
                        const PopupMenuItem(
                          value: 'vaccination_view',
                          child: Row(
                            children: [
                              Icon(
                                Icons.vaccines_outlined,
                                color: Colors.deepPurple,
                              ),
                              SizedBox(width: 10),
                              Text('View Vaccination Details'),
                            ],
                          ),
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

      if (value == 'vaccination_view') {
        final latest = await doc.reference.get();

        if (!latest.exists) {
          throw Exception('Appointment no longer exists.');
        }

        final latestData = latest.data() ?? {};

        final latestStatus = (latestData['status'] ?? '')
            .toString()
            .trim()
            .toLowerCase();

        if (latestStatus != 'completed') {
          throw Exception(
            'Vaccination details are only available for completed appointments.',
          );
        }

        final latestVetId =
        (latestData['veterinarianId'] ?? latestData['vetId'] ?? '')
            .toString();

        if (latestVetId != widget.userId) {
          throw Exception(
            'You are not authorized to view these details.',
          );
        }

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _VetVaccinationDetailsScreen(
              appointmentId: doc.id,
            ),
          ),
        );
        return;
      }

      if (value == 'vaccination') {
        final latest = await doc.reference.get();

        if (!latest.exists) {
          throw Exception('Appointment no longer exists.');
        }

        final latestData = latest.data() ?? {};

        final latestStatus =
        (latestData['status'] ?? '').toString().trim().toLowerCase();

        if (latestStatus != 'accepted') {
          throw Exception(
            'Vaccination can only be added to accepted appointments.',
          );
        }

        final latestVetId =
        (latestData['veterinarianId'] ?? latestData['vetId'] ?? '')
            .toString();

        if (latestVetId != widget.userId) {
          throw Exception(
            'You are not authorized to update this appointment.',
          );
        }

        await _showAppointmentVaccinationDialog(
          context: context,
          appointmentId: doc.id,
          appointment: latestData,
          veterinarianId: widget.userId,
        );
        return;
      }

      // Only accept/reject status changes are handled here.
      // Consultation completion is saved by PrescriptionScreen.
      if (value != 'accepted' && value != 'rejected') {
        return;
      }

      final latest = await doc.reference.get();

      if (!latest.exists) {
        throw Exception('Appointment no longer exists.');
      }

      final latestData = latest.data() ?? {};

      final latestStatus = (latestData['status'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      final latestVetId =
      (latestData['veterinarianId'] ?? latestData['vetId'] ?? '')
          .toString();

      if (latestVetId != widget.userId) {
        throw Exception(
          'You are not authorized to update this appointment.',
        );
      }

      if (value == 'accepted' && latestStatus != 'pending') {
        throw Exception(
          'Only pending appointments can be accepted.',
        );
      }

      if (value == 'rejected' && latestStatus != 'pending') {
        throw Exception(
          'Only pending appointments can be rejected.',
        );
      }

      final update = <String, dynamic>{
        'status': value,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (value == 'accepted') {
        update['acceptedAt'] = FieldValue.serverTimestamp();
      } else if (value == 'rejected') {
        update['rejectedAt'] = FieldValue.serverTimestamp();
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

  // =====================================================
  // APPOINTMENT VACCINATION DIALOG
  // ONLY ACCEPTED APPOINTMENTS ARE ALLOWED
  // =====================================================

  Future<void> _showAppointmentVaccinationDialog({
    required BuildContext context,
    required String appointmentId,
    required Map<String, dynamic> appointment,
    required String veterinarianId,
  }) async {
    final ownerId = (appointment['ownerId'] ?? '').toString();
    final petId = (appointment['petId'] ?? '').toString();
    final petName = (appointment['petName'] ?? 'Pet').toString();

    final appointmentStatus =
    (appointment['status'] ?? '').toString().trim().toLowerCase();

    if (appointmentStatus != 'accepted') {
      pvSnack(
        context,
        'Vaccination can only be added to accepted appointments.',
      );
      return;
    }

    if (ownerId.isEmpty || petId.isEmpty) {
      pvSnack(
        context,
        'Appointment pet or owner information is missing.',
      );
      return;
    }

    final firestore = FirebaseFirestore.instance;
    String petType = (appointment['petType'] ?? '').toString();

    try {
      final petDoc = await firestore.collection('pets').doc(petId).get();

      if (!petDoc.exists) {
        throw Exception('Pet profile not found.');
      }

      final petData = petDoc.data() ?? {};

      if ((petData['ownerId'] ?? '').toString() != ownerId) {
        throw Exception('Pet owner does not match this appointment.');
      }

      petType = (petData['type'] ?? petType).toString();
    } catch (e) {
      if (context.mounted) {
        pvSnack(context, 'Could not verify pet: $e');
      }
      return;
    }

    if (petType.trim().isEmpty) petType = 'dog';

    final vaccines = vaccinesFor(petType);

    if (vaccines.isEmpty) {
      pvSnack(context, 'No vaccines are available for this pet type.');
      return;
    }

    String selectedVaccine = vaccines.first;
    DateTime recommendedDate = DateTime.now().add(
      const Duration(days: 7),
    );

    final notesController = TextEditingController();
    bool saving = false;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text('Add Vaccination for $petName'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pet: $petName',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('Pet type: $petType'),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: selectedVaccine,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Select Vaccine',
                          border: OutlineInputBorder(),
                        ),
                        items: vaccines.map((vaccine) {
                          return DropdownMenuItem<String>(
                            value: vaccine,
                            child: Text(vaccine),
                          );
                        }).toList(),
                        onChanged: saving
                            ? null
                            : (value) {
                          if (value != null) {
                            setDialogState(() {
                              selectedVaccine = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Recommended Date'),
                        subtitle: Text(
                          '${recommendedDate.day}/'
                              '${recommendedDate.month}/'
                              '${recommendedDate.year}',
                        ),
                        trailing: const Icon(Icons.calendar_month),
                        onTap: saving
                            ? null
                            : () async {
                          final now = DateTime.now();

                          final date = await showDatePicker(
                            context: dialogContext,
                            initialDate: recommendedDate,
                            firstDate: DateTime(
                              now.year,
                              now.month,
                              now.day,
                            ),
                            lastDate: now.add(
                              const Duration(days: 730),
                            ),
                          );

                          if (date != null) {
                            setDialogState(() {
                              recommendedDate = date;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: notesController,
                        enabled: !saving,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Instructions / Notes',
                          hintText: 'Enter vaccination instructions...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: saving
                        ? null
                        : () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                      setDialogState(() => saving = true);

                      try {
                        final currentUser =
                            FirebaseAuth.instance.currentUser;

                        if (currentUser == null ||
                            currentUser.uid != veterinarianId) {
                          throw Exception(
                            'Please sign in with your veterinarian account.',
                          );
                        }

                        final vetDoc = await firestore
                            .collection('users')
                            .doc(veterinarianId)
                            .get();

                        if (!vetDoc.exists) {
                          throw Exception(
                            'Veterinarian profile not found.',
                          );
                        }

                        final vetData = vetDoc.data() ?? {};

                        if ((vetData['role'] ?? '')
                            .toString()
                            .trim()
                            .toLowerCase() !=
                            'veterinarian') {
                          throw Exception(
                            'Only veterinarians can recommend vaccines.',
                          );
                        }

                        if ((vetData['verificationStatus'] ?? '')
                            .toString()
                            .trim()
                            .toLowerCase() !=
                            'approved') {
                          throw Exception(
                            'Your veterinarian account is not approved.',
                          );
                        }

                        final appointmentDoc = await firestore
                            .collection('appointments')
                            .doc(appointmentId)
                            .get();

                        if (!appointmentDoc.exists) {
                          throw Exception(
                            'Appointment no longer exists.',
                          );
                        }

                        final latestAppointment =
                            appointmentDoc.data() ?? {};

                        final latestVetId =
                        (latestAppointment['veterinarianId'] ??
                            latestAppointment['vetId'] ??
                            '')
                            .toString();

                        if (latestVetId != veterinarianId ||
                            (latestAppointment['ownerId'] ?? '')
                                .toString() !=
                                ownerId ||
                            (latestAppointment['petId'] ?? '')
                                .toString() !=
                                petId) {
                          throw Exception(
                            'Appointment details could not be verified.',
                          );
                        }

                        final latestStatus =
                        (latestAppointment['status'] ?? '')
                            .toString()
                            .trim()
                            .toLowerCase();

                        if (latestStatus != 'accepted') {
                          throw Exception(
                            'Vaccination cannot be added because this appointment is no longer accepted.',
                          );
                        }

                        final appointmentStart =
                        latestAppointment['appointmentDate'];
                        final appointmentEnd =
                        latestAppointment['endTime'];

                        if (appointmentStart is! Timestamp ||
                            appointmentEnd is! Timestamp) {
                          throw Exception(
                            'Appointment start or end time is missing. '
                                'Please use a newly published time slot.',
                          );
                        }

                        final now = DateTime.now();

                        if (!now.isBefore(appointmentEnd.toDate()) ||
                            now.isBefore(appointmentStart.toDate())) {
                          throw Exception(
                            'Vaccination can only be added during the appointment time.',
                          );
                        }

                        final veterinarianName =
                        (vetData['fullName'] ?? 'Veterinarian')
                            .toString();

                        await firestore
                            .collection('vaccinationRecommendations')
                            .add({
                          'appointmentId': appointmentId,
                          'recommendationSource': 'appointment',
                          'veterinarianId': veterinarianId,
                          'veterinarianName': veterinarianName,
                          'ownerId': ownerId,
                          'petId': petId,
                          'petName': petName,
                          'petType': petType,
                          'vaccine': selectedVaccine,
                          'recommendedDate': Timestamp.fromDate(
                            DateTime(
                              recommendedDate.year,
                              recommendedDate.month,
                              recommendedDate.day,
                            ),
                          ),
                          'notes': notesController.text.trim(),
                          'status': 'pending',
                          'createdAt': FieldValue.serverTimestamp(),
                        });

                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }

                        if (context.mounted) {
                          pvSnack(
                            context,
                            'Vaccination recommendation sent to pet owner.',
                          );
                        }
                      } catch (e) {
                        if (dialogContext.mounted) {
                          setDialogState(() => saving = false);

                          ScaffoldMessenger.of(dialogContext)
                              .showSnackBar(
                            SnackBar(
                              content: Text(
                                'Could not send recommendation: $e',
                              ),
                            ),
                          );
                        }
                      }
                    },
                    icon: saving
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                        : const Icon(Icons.send),
                    label: Text(
                      saving ? 'Sending...' : 'Send Recommendation',
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      notesController.dispose();
    }
  }
}

// =====================================================
// STATUS COUNTS
// =====================================================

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
      avatar: const Icon(Icons.circle, size: 10, color: pvPurple),
      label: Text('$label: $count'),
    );
  }
}

// =====================================================
// VETERINARIAN MEDICAL RECORDS
// =====================================================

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
          .where('veterinarianId', isEqualTo: veterinarianId)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline, color: Colors.red),
              title: const Text(
                'Unable to load patient medical records.',
              ),
              subtitle: Text(snap.error.toString()),
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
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
                      'Prescription: ${x['prescription'] ?? 'Not provided'}',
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

// =====================================================
// VETERINARIAN AVAILABLE SLOT MANAGER
// =====================================================
class _VetSlotManager extends StatefulWidget {
  final String veterinarianId;
  final bool enabled;

  const _VetSlotManager({
    required this.veterinarianId,
    required this.enabled,
    super.key,
  });

  @override
  State<_VetSlotManager> createState() =>
      _VetSlotManagerState();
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

  // =====================================================
  // NOTIFY ALL PET OWNERS ABOUT NEW VET SLOT
  // =====================================================

  Future<void> _notifyPetOwnersAboutNewSlot({
    required String slotId,
    required DateTime slotDate,
    required DateTime startDateTime,
    required DateTime endDateTime,
  }) async {
    try {
      final ownersSnapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'pet_owner')
          .get();

      if (ownersSnapshot.docs.isEmpty) {
        debugPrint('No pet owners found for new slot notification.');
        return;
      }

      final dateText =
          '${slotDate.day.toString().padLeft(2, '0')}/'
          '${slotDate.month.toString().padLeft(2, '0')}/'
          '${slotDate.year}';

      final timeText =
          '${_formatTime(startDateTime)} - '
          '${_formatTime(endDateTime)}';

      const batchLimit = 450;

      for (int i = 0; i < ownersSnapshot.docs.length; i += batchLimit) {
        final batch = _firestore.batch();

        final end = (i + batchLimit < ownersSnapshot.docs.length)
            ? i + batchLimit
            : ownersSnapshot.docs.length;

        final owners = ownersSnapshot.docs.sublist(i, end);

        for (final owner in owners) {
          final notificationRef =
          _firestore.collection('notifications').doc();

          batch.set(notificationRef, {
            'recipientId': owner.id,
            'recipientRole': 'pet_owner',

            'senderId': widget.veterinarianId,
            'senderRole': 'veterinarian',

            'type': 'Update',
            'category': 'New slot published',

            'title': 'New Vet Slot Available',

            'message':
            'A veterinarian has published a new appointment slot. '
                'You can now book a consultation.\n\n'
                'Date: $dateText\n'
                'Time: $timeText',

            'slotId': slotId,
            'veterinarianId': widget.veterinarianId,

            'read': false,
            'isCompleted': false,

            'createdAt': FieldValue.serverTimestamp(),
            'deliveryStatus': 'in_app',
          });
        }

        await batch.commit();
      }

      debugPrint(
        'New vet slot notifications sent to '
            '${ownersSnapshot.docs.length} pet owners.',
      );
    } catch (e, stack) {
      // Notification failure should not undo the published slot.
      debugPrint('New vet slot notification failed: $e');
      debugPrintStack(stackTrace: stack);
    }
  }

  // =====================================================
  // SELECT DATE
  // =====================================================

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

  // =====================================================
  // ADD SLOT + SEND PET OWNER NOTIFICATIONS
  // =====================================================

  Future<void> _addSlot() async {
    if (!widget.enabled || _saving) return;

    final slotDate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    final startTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'Select slot start time',
    );

    if (startTime == null || !mounted) return;

    final startDateTime = DateTime(
      slotDate.year,
      slotDate.month,
      slotDate.day,
      startTime.hour,
      startTime.minute,
    );

    if (!startDateTime.isAfter(DateTime.now())) {
      pvSnack(context, 'Please select a future start time.');
      return;
    }

    final suggestedEndMinutes =
        startTime.hour * 60 + startTime.minute + 30;

    final safeEndMinutes = suggestedEndMinutes <= 1439
        ? suggestedEndMinutes
        : startTime.hour * 60 + startTime.minute;

    final initialEndTime = TimeOfDay(
      hour: safeEndMinutes ~/ 60,
      minute: safeEndMinutes % 60,
    );

    final endTime = await showTimePicker(
      context: context,
      initialTime: initialEndTime,
      helpText: 'Select slot end time',
    );

    if (endTime == null || !mounted) return;

    final endDateTime = DateTime(
      slotDate.year,
      slotDate.month,
      slotDate.day,
      endTime.hour,
      endTime.minute,
    );

    if (!endDateTime.isAfter(startDateTime)) {
      pvSnack(context, 'End time must be later than start time.');
      return;
    }

    setState(() => _saving = true);

    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        throw Exception('Please login again.');
      }

      if (currentUser.uid != widget.veterinarianId) {
        throw Exception('Your veterinarian account does not match.');
      }

      final userDoc = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .get();

      if (!userDoc.exists) {
        throw Exception('User profile not found.');
      }

      final userData = userDoc.data() ?? {};

      final role =
      (userData['role'] ?? '').toString().trim().toLowerCase();

      final verificationStatus =
      (userData['verificationStatus'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      if (role != 'veterinarian') {
        throw Exception('Your account role is not veterinarian.');
      }

      if (verificationStatus != 'approved') {
        throw Exception('Your veterinarian account is not approved.');
      }

      final slotId = _slotDocumentId(slotDate, startTime);
      final slotRef = _slots.doc(slotId);

      // First publish the actual appointment slot.
      await _firestore.runTransaction((transaction) async {
        final existing = await transaction.get(slotRef);

        if (existing.exists) {
          throw Exception('This appointment start time already exists.');
        }

        transaction.set(slotRef, {
          'veterinarianId': currentUser.uid,
          'dateKey': _dateKey(slotDate),
          'slotTime': Timestamp.fromDate(startDateTime),
          'timeSlot': _formatTime(startDateTime),
          'endTime': Timestamp.fromDate(endDateTime),
          'endTimeSlot': _formatTime(endDateTime),
          'timeRange':
          '${_formatTime(startDateTime)} - '
              '${_formatTime(endDateTime)}',
          'status': 'available',
          'bookedBy': null,
          'appointmentId': null,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      // After successful publication, notify all pet owners.
      await _notifyPetOwnersAboutNewSlot(
        slotId: slotId,
        slotDate: slotDate,
        startDateTime: startDateTime,
        endDateTime: endDateTime,
      );

      if (mounted) {
        pvSnack(context, 'Appointment slot published successfully.');
      }
    } catch (e) {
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

  // =====================================================
  // DELETE SLOT
  // =====================================================

  Future<void> _deleteSlot(
      BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) async {
    final data = doc.data();

    if (data['status'] != 'available') {
      pvSnack(context, 'Booked appointments cannot be deleted.');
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
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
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
            latestData?['veterinarianId'] != widget.veterinarianId) {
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

  // =====================================================
  // UI
  // =====================================================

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
                  title: Text('No appointment slots published yet.'),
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

                final displayRange =
                (data['timeRange'] ?? '').toString().isNotEmpty
                    ? data['timeRange'].toString()
                    : data['timeSlot']?.toString() ??
                    _formatTime(date);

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
                      displayRange,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '$dateText\nStatus: ${status.toUpperCase()}',
                    ),
                    isThreeLine: true,
                    trailing: isAvailable
                        ? IconButton(
                      tooltip: 'Remove slot',
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                      onPressed: () => _deleteSlot(context, doc),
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

// =====================================================
// VETERINARIAN - COMPLETED APPOINTMENT VACCINATION DETAILS
// READ ONLY
// =====================================================

class _VetVaccinationDetailsScreen extends StatelessWidget {
  final String appointmentId;

  const _VetVaccinationDetailsScreen({
    required this.appointmentId,
  });

  DateTime? _getDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _formatDate(dynamic value) {
    final date = _getDate(value);

    if (date == null) return 'Not provided';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in again.')),
      );
    }

    final stream = FirebaseFirestore.instance
        .collection('vaccinationRecommendations')
        .where('appointmentId', isEqualTo: appointmentId)
        .where('veterinarianId', isEqualTo: currentUser.uid)
        .where('recommendationSource', isEqualTo: 'appointment')
        .snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text('Vaccination Details')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load vaccination details.\n'
                      '${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs.toList()
            ..sort((a, b) {
              final dateA =
                  _getDate(a.data()['createdAt']) ?? DateTime(2000);
              final dateB =
                  _getDate(b.data()['createdAt']) ?? DateTime(2000);
              return dateB.compareTo(dateA);
            });

          if (docs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.vaccines_outlined,
                      size: 55,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No Vaccination Recommendations',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'No vaccination recommendation was found '
                          'for this appointment.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: pvLavender,
                        child: Icon(
                          Icons.visibility_outlined,
                          color: pvPurple,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Vaccination History',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Read-only vaccination recommendations '
                                  'for this completed appointment.',
                              style: TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ...docs.map((doc) {
                final data = doc.data();

                final vaccine = (data['vaccine'] ?? 'Vaccine').toString();
                final petName = (data['petName'] ?? 'Pet').toString();
                final veterinarianName =
                (data['veterinarianName'] ?? 'Veterinarian').toString();
                final notes = (data['notes'] ?? '').toString().trim();
                final status =
                (data['status'] ?? 'pending').toString().trim();

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: pvLavender,
                              child: Icon(
                                Icons.vaccines_outlined,
                                color: pvPurple,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                vaccine,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        _VaccinationInfoRow(
                          label: 'Pet Name',
                          value: petName,
                        ),
                        _VaccinationInfoRow(
                          label: 'Recommended Date',
                          value: _formatDate(data['recommendedDate']),
                        ),
                        _VaccinationInfoRow(
                          label: 'Veterinarian',
                          value: veterinarianName,
                        ),
                        _VaccinationInfoRow(
                          label: 'Recommendation Status',
                          value: status.isEmpty ? 'Not provided' : status,
                        ),
                        if (notes.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'Instructions / Notes',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: pvLavender.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(notes),
                          ),
                        ],
                        const SizedBox(height: 8),
                        const Align(
                          alignment: Alignment.centerRight,
                          child: Chip(
                            avatar: Icon(Icons.lock_outline, size: 15),
                            label: Text('Read Only'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

// =====================================================
// VACCINATION INFO ROW
// =====================================================

class _VaccinationInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _VaccinationInfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}