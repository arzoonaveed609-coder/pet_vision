import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/models/appointment_model.dart';
import 'package:pet_vision/screens/vet_finder/appointment_flow_screens.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';

class MyRequestsScreen extends StatelessWidget {
  const MyRequestsScreen({super.key});

  Widget _list(String collection, Widget Function(String, Map<String, dynamic>) tile) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection(collection)
            .where('ownerId', isEqualTo: FirebaseAuth.instance.currentUser?.uid).snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Could not load: ${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          if (snap.data!.docs.isEmpty) return const Center(child: Text('No requests yet.'));
          return ListView(padding: const EdgeInsets.all(16),
              children: snap.data!.docs.map((d) => Card(child: tile(d.id, d.data()))).toList());
        },
      );

  @override
  Widget build(BuildContext context) => DefaultTabController(length: 2, child: Scaffold(
    appBar: AppBar(title: const Text('My requests'),
        bottom: const TabBar(tabs: [Tab(text: 'Appointments'), Tab(text: 'Bookings')])),
    body: TabBarView(children: [
      _list('appointments', (id, data) {
        final a = AppointmentModel.fromMap(id, data);
        final when = a.date == null ? '' : '\n${fmtDateShort(a.date!)} • ${data['timeSlot'] ?? fmtClock(a.date!)}';
        return ListTile(
            title: Text('${a.petName} with ${a.veterinarianName}'),
            subtitle: Text('${a.reason}$when'),
            isThreeLine: when.isNotEmpty,
            trailing: StatusChip(label: statusLabel(a.status), color: statusColor(a.status)),
            onTap: () => openAppointment(context, id, a.status));
      }),
      _list('serviceBookings', (id, b) => ListTile(
          title: Text('${b['serviceName'] ?? 'Service'}'),
          subtitle: Text('${b['petName'] ?? 'Pet'} • ${b['timeSlot'] ?? 'Time pending'}'),
          isThreeLine: true,
          trailing: Text('${b['status'] ?? 'pending'}'),
          onTap: () => _showBookingActions(context, id, b))),
    ]),
  ));

  Future<void> _showBookingActions(BuildContext context, String bookingId, Map<String, dynamic> booking) async {
    final status = '${booking['status'] ?? 'pending'}'.toLowerCase();
    final canReview = (status == 'accepted' || status == 'confirmed' || status == 'completed') && booking['reviewSubmitted'] != true;
    final rating = ValueNotifier<int>(5);
    final review = TextEditingController();
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${booking['serviceName'] ?? 'Service'}', style: Theme.of(ctx).textTheme.titleLarge),
        const SizedBox(height: 8), Text('Status: ${booking['status'] ?? 'pending'}'),
        const SizedBox(height: 12),
        if (canReview) ...[
          const Text('Rate & Review', style: TextStyle(fontWeight: FontWeight.bold)),
          ValueListenableBuilder<int>(valueListenable: rating, builder: (_, value, __) => Row(children: List.generate(5, (i) => IconButton(onPressed: () => rating.value = i + 1, icon: Icon(i < value ? Icons.star : Icons.star_border, color: Colors.amber))))),
          TextField(controller: review, maxLines: 3, decoration: const InputDecoration(labelText: 'Write your review')),
          const SizedBox(height: 12), SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () async {
            if (review.text.trim().isEmpty) return;
            final user = FirebaseAuth.instance.currentUser;
            if (user == null) return;
            try {
              await FirebaseFirestore.instance.collection('serviceReviews').add({'ownerId': user.uid, 'bookingId': bookingId, 'serviceId': booking['serviceId'], 'providerId': booking['providerId'], 'serviceName': booking['serviceName'], 'rating': rating.value, 'review': review.text.trim(), 'createdAt': FieldValue.serverTimestamp()});
              await FirebaseFirestore.instance.collection('serviceBookings').doc(bookingId).update({'reviewSubmitted': true});
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thank you for your review.')));
            } catch (e) { if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Could not submit review: $e'))); }
          }, child: const Text('Submit Review'))),
        ] else const Text('You can submit a review after the provider accepts or completes the booking.'),
      ]),
    ));
    rating.dispose(); review.dispose();
  }
}
