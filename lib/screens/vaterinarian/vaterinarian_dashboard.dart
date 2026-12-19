import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pet_vision/cloudinary_service.dart';
import 'package:pet_vision/screens/consultation/consultation_screens.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/shared/role_widgets.dart';
import 'package:pet_vision/services/location_service.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class VeterinarianDashboard extends StatefulWidget {
  final User user;
  final Map<String, dynamic> profile;
  const VeterinarianDashboard({super.key, required this.user, required this.profile});
  @override
  State<VeterinarianDashboard> createState() => _VeterinarianDashboardState();
}

class _VeterinarianDashboardState extends State<VeterinarianDashboard> with WidgetsBindingObserver {
  DocumentReference<Map<String, dynamic>> get _ref =>
      FirebaseFirestore.instance.collection('users').doc(widget.user.uid);

  /// Presence flag shown to pet owners in the consultation chat ("Online").
  void _presence(bool online) {
    _ref.set({'isOnline': online, 'lastActive': FieldValue.serverTimestamp()}, SetOptions(merge: true)).catchError((_) {});
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _presence(true);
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
      final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 1200);
      if (file == null) return;
      final url = await CloudinaryService.uploadImage(await file.readAsBytes(), 'vet_${widget.user.uid}.jpg');
      await _ref.set({'photoUrl': url}, SetOptions(merge: true));
      if (mounted) pvSnack(context, 'Profile photo updated.');
    } catch (e) {
      if (mounted) pvSnack(context, 'Could not update photo: $e');
    }
  }

  Future<void> _updateLocation() async {
    try {
      final r = await LocationService.current();
      await _ref.set({
        'latitude': r.lat,
        'longitude': r.lng,
        if ('${widget.profile['city'] ?? ''}'.isEmpty && r.label != 'Current location') 'city': r.label,
      }, SetOptions(merge: true));
      if (mounted) pvSnack(context, 'Clinic location updated.');
    } on LocationException catch (e) {
      if (mounted) pvSnack(context, e.message);
    } catch (e) {
      if (mounted) pvSnack(context, 'Could not update location: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final profile = widget.profile;
    final approved = profile['verificationStatus'] == 'approved';
    return RoleScaffold(
      title: 'Veterinarian Portal',
      subtitle: 'Welcome, ${profile['fullName'] ?? 'Doctor'}',
      icon: Icons.medical_services_outlined,
      destinations: const ['Appointments', 'Patient Records', 'My Profile'],
      children: [
        VerificationBanner(approved: approved, role: 'Veterinarian'),
        const SectionTitle('Appointment requests'),
        _AppointmentManager(userId: user.uid, veterinarian: true, enabled: approved),
        const SectionTitle('Recent patient medical records'),
        _VeterinarianMedicalRecords(veterinarianId: user.uid),
        const SectionTitle('Professional profile'),
        InfoCard(items: {
          'Name': profile['fullName'] ?? '',
          'Clinic': profile['clinicName'] ?? 'Not provided',
          'City / Area': profile['city'] ?? 'Not provided',
          'Qualification': profile['qualification'] ?? 'Not provided',
          'Experience': profile['experience'] ?? 'Not provided',
          'Verification': approved ? 'Verified' : 'Pending admin verification',
        }),
        const SizedBox(height: 8),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined, color: pvPurple),
              title: const Text('Update profile photo'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _updatePhoto,
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.my_location, color: pvPurple),
              title: const Text('Update clinic location'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _updateLocation,
            ),
          ]),
        ),
      ],
    );
  }
}

class _AppointmentManager extends StatelessWidget {
  final String userId;
  final bool veterinarian, enabled;
  const _AppointmentManager({required this.userId, required this.veterinarian, required this.enabled});

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('appointments')
        .where(veterinarian ? 'veterinarianId' : 'ownerId', isEqualTo: userId);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return Text('Unable to load appointments: ${snap.error}');
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snap.data!.docs.toList()
          ..sort((a, b) => (tsToDate(b.data()['createdAt']) ?? DateTime.now())
              .compareTo(tsToDate(a.data()['createdAt']) ?? DateTime.now()));
        if (docs.isEmpty) return const Card(child: ListTile(title: Text('No appointment requests yet.')));
        return Column(
            children: docs.map((d) {
              final x = d.data();
              final status = (x['status'] ?? 'pending').toString();
              final date = tsToDate(x['appointmentDate']);
              final when = date == null ? '' : '\n${fmtDateShort(date)} • ${x['timeSlot'] ?? fmtClock(date)}';
              return Card(
                  child: ListTile(
                    title: Text('${x['petName'] ?? 'Pet'} • ${x['ownerName'] ?? 'Pet owner'}'),
                    subtitle: Text('${x['reason'] ?? 'Consultation'}$when\nStatus: $status'),
                    isThreeLine: true,
                    onTap: status == 'accepted' || status == 'completed' ? () => openConsultationChat(context, d.id) : null,
                    trailing: veterinarian && enabled && status != 'rejected'
                        ? PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'chat') {
                            openConsultationChat(context, d.id);
                          } else if (v == 'consultation') {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => PrescriptionScreen(appointmentId: d.id, editable: true)));
                          } else if (v == 'view') {
                            Navigator.push(
                                context, MaterialPageRoute(builder: (_) => ConsultationDetailsScreen(appointmentId: d.id)));
                          } else {
                            d.reference.update({'status': v, 'updatedAt': FieldValue.serverTimestamp()});
                          }
                        },
                        itemBuilder: (_) => [
                          if (status == 'pending') const PopupMenuItem(value: 'accepted', child: Text('Accept')),
                          if (status == 'pending') const PopupMenuItem(value: 'rejected', child: Text('Reject')),
                          if (status == 'accepted') const PopupMenuItem(value: 'chat', child: Text('Open consultation chat')),
                          if (status == 'accepted')
                            const PopupMenuItem(value: 'consultation', child: Text('Add diagnosis / prescription')),
                          if (status == 'completed') const PopupMenuItem(value: 'chat', child: Text('Open consultation chat')),
                          if (status == 'completed') const PopupMenuItem(value: 'view', child: Text('Consultation details')),
                          if (status == 'completed')
                            const PopupMenuItem(value: 'consultation', child: Text('Edit diagnosis / prescription')),
                        ])
                        : null,
                  ));
            }).toList());
      },
    );
  }
}

class _VeterinarianMedicalRecords extends StatelessWidget {
  final String veterinarianId;
  const _VeterinarianMedicalRecords({required this.veterinarianId});
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('medicalRecords').where('veterinarianId', isEqualTo: veterinarianId).snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return Text('Unable to load medical records: ${snap.error}');
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      if (snap.data!.docs.isEmpty) return const Card(child: ListTile(title: Text('No consultation records yet.')));
      return Column(children: snap.data!.docs.map((d) {
        final x = d.data();
        return Card(child: ListTile(
          title: Text('${x['petName'] ?? 'Pet'} • ${x['diagnosis'] ?? 'Consultation'}'),
          subtitle: Text('${x['treatment'] ?? ''}\nPrescription: ${x['prescription'] ?? 'Not provided'}'),
          isThreeLine: true,
        ));
      }).toList());
    },
  );
}
