import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/screens/consultation/consultation_screens.dart';
import 'package:pet_vision/screens/pet_owner/my_request_screen.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/vet_finder/appointment_flow_screens.dart';
import 'package:pet_vision/screens/vet_finder/find_vet_screen.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

/// Home: "Online Veterinary Consultation" hero card.
class OnlineConsultationCard extends StatelessWidget {
  const OnlineConsultationCard({super.key});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FindVetScreen())),
    borderRadius: BorderRadius.circular(22),
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF9B83E6), Color(0xFF7252C7)]),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white.withOpacity(.22), borderRadius: BorderRadius.circular(18)),
          child: const Icon(Icons.medical_services_outlined, color: Colors.white, size: 40),
        ),
        const SizedBox(width: 16),
        const Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Online Veterinary\nConsultation', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
            SizedBox(height: 4),
            Text('Connect with expert vets\nfrom anywhere', style: TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),
      ]),
    ),
  );
}

/// Home: "Your Appointments" with a Join Consultation button for accepted ones.
class YourAppointmentsSection extends StatelessWidget {
  const YourAppointmentsSection({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Your Appointments', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: pvInk)),
        TextButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyRequestsScreen())),
          child: const Text('View All'),
        ),
      ]),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('appointments').where('ownerId', isEqualTo: uid).snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Text('Could not load appointments: ${snap.error}');
          if (!snap.hasData) return const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: pvPurple)));
          final today = DateTime.now();
          final start = DateTime(today.year, today.month, today.day);
          final list = snap.data!.docs.where((d) {
            final st = '${d.data()['status'] ?? 'pending'}';
            final dt = tsToDate(d.data()['appointmentDate']);
            return (st == 'pending' || st == 'accepted') && dt != null && !dt.isBefore(start);
          }).toList()
            ..sort((a, b) => tsToDate(a.data()['appointmentDate'])!.compareTo(tsToDate(b.data()['appointmentDate'])!));
          if (list.isEmpty) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFECE8F4))),
              child: const Text('No upcoming appointments.'),
            );
          }
          return Column(children: [for (final d in list.take(2)) _AppointmentCard(id: d.id, a: d.data())]);
        },
      ),
    ]);
  }
}

class _AppointmentCard extends StatelessWidget {
  final String id;
  final Map<String, dynamic> a;
  const _AppointmentCard({required this.id, required this.a});
  @override
  Widget build(BuildContext context) {
    final status = '${a['status'] ?? 'pending'}';
    final date = tsToDate(a['appointmentDate']);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFECE8F4))),
      child: Column(children: [
        InkWell(
          onTap: () => openAppointment(context, id, status),
          child: Row(children: [
            VetAvatar(url: '${a['vetPhotoUrl'] ?? ''}', radius: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${a['veterinarianName'] ?? 'Veterinarian'}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text(date == null ? '' : '${fmtDateShort(date)} • ${fmtClock(date)}', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                const SizedBox(height: 4),
                StatusChip(label: statusLabel(status), color: statusColor(status)),
              ]),
            ),
          ]),
        ),
        if (status == 'accepted') ...[
          const SizedBox(height: 12),
          PvButton(label: 'Join Consultation', icon: Icons.videocam, onPressed: () => openConsultationChat(context, id)),
        ],
      ]),
    );
  }
}

/// Home: "Quick Actions" row to message a veterinarian.
class SendMessageTile extends StatelessWidget {
  const SendMessageTile({super.key});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => sendMessageToVeterinarian(context),
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFECE8F4))),
      child: Row(children: const [
        Icon(Icons.chat_bubble_outline, color: pvPurple),
        SizedBox(width: 14),
        Expanded(child: Text('Send Message to Veterinarian', style: TextStyle(fontWeight: FontWeight.w600))),
        Icon(Icons.chevron_right),
      ]),
    ),
  );
}
