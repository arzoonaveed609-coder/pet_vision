import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/screens/shared/role_widgets.dart';

class VeterinarianDashboard extends StatelessWidget {
  final User user;
  final Map<String, dynamic> profile;
  const VeterinarianDashboard({super.key, required this.user, required this.profile});

  @override
  Widget build(BuildContext context) {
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
          'Qualification': profile['qualification'] ?? 'Not provided',
          'Experience': profile['experience'] ?? 'Not provided',
          'Verification': approved ? 'Verified' : 'Pending admin verification',
        }),
      ],
    );
  }
}

class _AppointmentManager extends StatelessWidget {
  final String userId; final bool veterinarian, enabled;
  const _AppointmentManager({required this.userId, required this.veterinarian, required this.enabled});
  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance.collection('appointments')
        .where(veterinarian ? 'veterinarianId' : 'ownerId', isEqualTo: userId);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return Text('Unable to load appointments: ${snap.error}');
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        if (snap.data!.docs.isEmpty) return const Card(child: ListTile(title: Text('No appointment requests yet.')));
        return Column(children: snap.data!.docs.map((d) {
          final x = d.data(); final status = (x['status'] ?? 'pending').toString();
          return Card(child: ListTile(
            title: Text('${x['petName'] ?? 'Pet'} • ${x['ownerName'] ?? 'Pet owner'}'),
            subtitle: Text('${x['reason'] ?? 'Consultation'}\nStatus: $status'),
            isThreeLine: true,
            trailing: veterinarian && enabled && status != 'rejected' && status != 'completed'
                ? PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'consultation') {
                    _showConsultationDialog(context, d.reference, x);
                  } else {
                    d.reference.update({'status': v, 'updatedAt': FieldValue.serverTimestamp()});
                  }
                },
                itemBuilder: (_) => [
                  if (status == 'pending') const PopupMenuItem(value: 'accepted', child: Text('Accept')),
                  if (status == 'pending') const PopupMenuItem(value: 'rejected', child: Text('Reject')),
                  if (status == 'accepted') const PopupMenuItem(value: 'consultation', child: Text('Add diagnosis / prescription')),
                ])
                : null,
          ));
        }).toList());
      },
    );
  }
}

Future<void> _showConsultationDialog(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> appointmentRef,
    Map<String, dynamic> appointment,
    ) async {
  final diagnosis = TextEditingController();
  final treatment = TextEditingController();
  final prescription = TextEditingController();
  final formKey = GlobalKey<FormState>();
  await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
    title: const Text('Consultation notes'),
    content: SizedBox(width: 380, child: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextFormField(controller: diagnosis, decoration: const InputDecoration(labelText: 'Diagnosis / observations'), validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null),
      const SizedBox(height: 10),
      TextField(controller: treatment, decoration: const InputDecoration(labelText: 'Treatment / advice'), maxLines: 3),
      const SizedBox(height: 10),
      TextField(controller: prescription, decoration: const InputDecoration(labelText: 'Prescription details (if applicable)'), maxLines: 2),
    ])))),
    actions: [
      TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
      ElevatedButton(onPressed: () async {
        if (!(formKey.currentState?.validate() ?? false)) return;
        try {
          final record = {
            'appointmentId': appointmentRef.id,
            'ownerId': appointment['ownerId'],
            'petId': appointment['petId'],
            'petName': appointment['petName'],
            'veterinarianId': appointment['veterinarianId'],
            'diagnosis': diagnosis.text.trim(),
            'treatment': treatment.text.trim(),
            'prescription': prescription.text.trim(),
            'createdAt': FieldValue.serverTimestamp(),
          };
          await FirebaseFirestore.instance.collection('medicalRecords').add(record);
          await appointmentRef.update({
            'status': 'completed',
            'diagnosis': diagnosis.text.trim(),
            'treatment': treatment.text.trim(),
            'prescription': prescription.text.trim(),
            'completedAt': FieldValue.serverTimestamp(),
          });
          if (dialogContext.mounted) Navigator.pop(dialogContext);
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Consultation saved to pet medical history.')));
        } catch (e) {
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save consultation: $e')));
        }
      }, child: const Text('Save consultation')),
    ],
  ));
  diagnosis.dispose(); treatment.dispose(); prescription.dispose();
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
