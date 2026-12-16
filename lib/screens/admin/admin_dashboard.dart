import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/screens/shared/role_widgets.dart';

class AdminDashboard extends StatelessWidget {
  final User user;
  const AdminDashboard({super.key, required this.user});
  @override
  Widget build(BuildContext context) => RoleScaffold(
    title: 'Administration',
    subtitle: 'PetVision system management',
    icon: Icons.admin_panel_settings_outlined,
    destinations: const ['Verification', 'Users'],
    children: const [
      SectionTitle('Pending professional verification'),
      _AdminVerificationQueue(),
      SectionTitle('All users'),
      _AllUsers(),
    ],
  );
}

class _AdminVerificationQueue extends StatelessWidget {
  const _AdminVerificationQueue();
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('users').where('verificationStatus', isEqualTo: 'pending').snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return Text('Verification queue error: ${snap.error}');
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      if (snap.data!.docs.isEmpty) return const Card(child: ListTile(title: Text('No pending verifications.')));
      return Column(children: snap.data!.docs.map((d) {
        final x = d.data(); final role = '${x['role'] ?? ''}';
        return Card(child: ListTile(
          title: Text('${x['fullName'] ?? x['email'] ?? 'Applicant'}'),
          subtitle: Text('${roleNames[role] ?? role} • ${x['qualification'] ?? x['businessName'] ?? ''}'),
          trailing: PopupMenuButton<String>(
            onSelected: (v) => d.reference.update({'verificationStatus': v, 'verifiedAt': v == 'approved' ? FieldValue.serverTimestamp() : null}),
            itemBuilder: (_) => const [PopupMenuItem(value: 'approved', child: Text('Approve')), PopupMenuItem(value: 'rejected', child: Text('Reject'))],
          ),
        ));
      }).toList());
    },
  );
}

class _AllUsers extends StatelessWidget {
  const _AllUsers();
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('users').snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return Text('Unable to load users: ${snap.error}');
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      return Column(children: snap.data!.docs.map((d) {
        final x = d.data();
        return Card(child: ListTile(
          title: Text('${x['fullName'] ?? x['email'] ?? 'User'}'),
          subtitle: Text('${roleNames[x['role']] ?? x['role']}, ${x['verificationStatus'] ?? ''}'),
        ));
      }).toList());
    },
  );
}
