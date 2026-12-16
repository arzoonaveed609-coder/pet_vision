import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/models/appointment_model.dart';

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
        return ListTile(
            title: Text('${a.petName} with ${a.veterinarianName}'),
            subtitle: Text(a.reason), trailing: Text(a.status));
      }),
      _list('serviceBookings', (id, b) => ListTile(
          title: Text('${b['serviceName'] ?? 'Service'}'),
          subtitle: Text('${b['petName'] ?? 'Pet'}'),
          trailing: Text('${b['status'] ?? 'pending'}'))),
    ]),
  ));
}
