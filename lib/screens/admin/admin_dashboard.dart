
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/screens/shared/role_widgets.dart';

class AdminDashboard extends StatelessWidget {
  final User user;

  const AdminDashboard({
    super.key,
    required this.user,
  });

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

// ADMIN VERIFICATION QUEUE

class _AdminVerificationQueue extends StatelessWidget {
  const _AdminVerificationQueue();

  Future<void> _updateVerification({
    required BuildContext context,
    required DocumentSnapshot<Map<String, dynamic>> document,
    required String status,
  }) async {
    try {
      final data = document.data() ?? {};
      final role = (data['role'] ?? '').toString().trim().toLowerCase();

      final db = FirebaseFirestore.instance;
      final batch = db.batch();

      // Update original user profile.
      batch.update(document.reference, {
        'verificationStatus': status,
        'verifiedAt': status == 'approved'
            ? FieldValue.serverTimestamp()
            : null,
      });

      // Publish approved veterinarian for Pet Owners.
      final serviceRef =
      db.collection('providerServices').doc(document.id);

      if (status == 'approved' && role == 'veterinarian') {
        batch.set(
          serviceRef,
          {
            'uid': document.id,
            'userId': document.id,
            'role': 'veterinarian',
            'verificationStatus': 'approved',
            'available': true,
            'fullName': data['fullName'] ?? 'Veterinarian',
            'email': data['email'] ?? '',
            'clinicName': data['clinicName'] ?? 'Veterinary Clinic',
            'qualification': data['qualification'] ?? '',
            'experience': data['experience'] ?? '',
            'city': data['city'] ?? '',
            'photoUrl': data['photoUrl'] ?? '',
            'latitude': data['latitude'],
            'longitude': data['longitude'],
            'rating': data['rating'],
            'reviewCount': data['reviewCount'] ?? 0,
            'slotWindows': data['slotWindows'] ?? [],
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      } else if (status == 'rejected' && role == 'veterinarian') {
        // Remove rejected veterinarian from public listing.
        batch.delete(serviceRef);
      }

      await batch.commit();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'approved'
                ? 'User approved successfully'
                : 'User rejected successfully',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Verification update failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('verificationStatus', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Text('Verification queue error: ${snap.error}');
        }

        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snap.data!.docs.isEmpty) {
          return const Card(
            child: ListTile(
              title: Text('No pending verifications.'),
            ),
          );
        }

        return Column(
          children: snap.data!.docs.map((d) {
            final data = d.data();
            final role = (data['role'] ?? '').toString();

            return Card(
              child: ListTile(
                title: Text(
                  '${data['fullName'] ?? data['email'] ?? 'Applicant'}',
                ),
                subtitle: Text(
                  '${roleNames[role] ?? role} • '
                      '${data['qualification'] ?? data['businessName'] ?? ''}',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (status) {
                    _updateVerification(
                      context: context,
                      document: d,
                      status: status,
                    );
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'approved',
                      child: Text('Approve'),
                    ),
                    PopupMenuItem(
                      value: 'rejected',
                      child: Text('Reject'),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

// ALL USERS

class _AllUsers extends StatelessWidget {
  const _AllUsers();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Text('Unable to load users: ${snap.error}');
        }

        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        return Column(
          children: snap.data!.docs.map((d) {
            final data = d.data();
            final role = '${data['role'] ?? ''}';

            return Card(
              child: ListTile(
                title: Text(
                  '${data['fullName'] ?? data['email'] ?? 'User'}',
                ),
                subtitle: Text(
                  '${roleNames[role] ?? role}, '
                      '${data['verificationStatus'] ?? ''}',
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
