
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
    destinations: const ['Verification', 'Services', 'Users'],
    children: const [
      SectionTitle('Registered Accounts'),
      _AdminRoleSummaryCards(),
      SectionTitle('Pending professional verification'),
      _AdminVerificationQueue(),
      SectionTitle('Service approval requests'),
      _AdminServiceApprovalQueue(),
      SectionTitle('All users'),
      _AllUsers(),
    ],
  );
}

// ============================================================
// ADMIN PROFESSIONAL VERIFICATION QUEUE
// ============================================================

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

      batch.update(document.reference, {
        'verificationStatus': status,
        'verifiedAt': status == 'approved'
            ? FieldValue.serverTimestamp()
            : null,
      });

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
        batch.delete(serviceRef);
      }

      await batch.commit();

      // Notify the applicant about the administrator's decision.
      try {
        await db.collection('notifications').add({
          'ownerId': document.id,
          'title': status == 'approved'
              ? 'Registration Approved'
              : 'Registration Rejected',
          'message': status == 'approved'
              ? 'Your ${role == 'veterinarian' ? 'veterinarian' : 'service provider'} registration has been approved. You can now access your dashboard.'
              : 'Your ${role == 'veterinarian' ? 'veterinarian' : 'service provider'} registration was rejected. Please contact PetVision support.',
          'type': 'Update',
          'category': 'Account verification',
          'read': false,
          'isCompleted': false,
          'deliveryStatus': 'in_app',
          'createdAt': FieldValue.serverTimestamp(),
          'scheduledAt': FieldValue.serverTimestamp(),
        });
      } catch (notificationError) {
        debugPrint('Approval notification error: $notificationError');
      }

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

// ============================================================
// ADMIN SERVICE APPROVAL QUEUE
// ============================================================

class _AdminServiceApprovalQueue extends StatelessWidget {
  const _AdminServiceApprovalQueue();

  static const Color purple = Color(0xFF7044D5);

  static const List<String> editableFields = [
    'name',
    'description',
    'type',
    'charge',
    'imageUrl',
    'address',
    'city',
    'latitude',
    'longitude',
  ];

  String _date(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    }

    if (date == null) return 'Not provided';

    return '${date.day.toString().padLeft(2, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.year}';
  }

  Widget _detail(String title, dynamic value) {
    final display = value == null || value.toString().trim().isEmpty
        ? 'Not provided'
        : value.toString();

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              display,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _notifyAllPetOwners({
    required String serviceName,
    required bool isEdit,
  }) async {
    final db = FirebaseFirestore.instance;

    final ownersSnapshot = await db
        .collection('users')
        .where('role', isEqualTo: 'pet_owner')
        .get();

    if (ownersSnapshot.docs.isEmpty) return;

    const batchSize = 450;

    for (var start = 0;
    start < ownersSnapshot.docs.length;
    start += batchSize) {
      final batch = db.batch();

      final end = (start + batchSize < ownersSnapshot.docs.length)
          ? start + batchSize
          : ownersSnapshot.docs.length;

      for (final owner
      in ownersSnapshot.docs.sublist(start, end)) {
        final notificationRef =
        db.collection('notifications').doc();

        batch.set(notificationRef, {
          'ownerId': owner.id,
          'title': 'New Service Available',
          'message':
          'A service provider has published a new service or updated an existing service.',
          'type': 'Update',
          'category': 'Service published or updated',
          'read': false,
          'isCompleted': false,
          'deliveryStatus': 'in_app',
          'createdAt': FieldValue.serverTimestamp(),
          'scheduledAt': FieldValue.serverTimestamp(),
        });
      } // Inner owner loop close

      await batch.commit();
    } // Outer batch loop close
  } // Helper method close


  Future<void> _processService({
    required BuildContext context,
    required String serviceId,
    required Map<String, dynamic> service,
    required bool isEdit,
    required bool approve,
  }) async {
    try {
      final ref = FirebaseFirestore.instance
          .collection('providerServices')
          .doc(serviceId);

      final update = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (isEdit) {
        final rawPending = service['pendingChanges'];

        final pending = rawPending is Map
            ? Map<String, dynamic>.from(rawPending)
            : <String, dynamic>{};

        if (approve) {
          for (final field in editableFields) {
            if (pending.containsKey(field)) {
              update[field] = pending[field];
            }
          }
        }

        update['pendingChanges'] = FieldValue.delete();
        update['hasPendingChanges'] = false;
      } else {
        update['verificationStatus'] =
        approve ? 'approved' : 'rejected';

        update['available'] = approve;

        update['verifiedAt'] =
        approve ? FieldValue.serverTimestamp() : null;
      }

      await ref.update(update);
      if (approve) {
        try {
          await _notifyAllPetOwners(
            serviceName: isEdit
                ? (service['pendingChanges'] is Map
                ? ((service['pendingChanges'] as Map)['name'] ??
                service['name'] ??
                'Pet Care Service')
                .toString()
                : (service['name'] ?? 'Pet Care Service').toString())
                : (service['name'] ?? 'Pet Care Service').toString(),
            isEdit: isEdit,
          );
        } catch (notificationError) {
          debugPrint(
            'Service notification error: $notificationError',
          );
        }
      }
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Service approved successfully.'
                : isEdit
                ? 'Edit request rejected. Published details remain unchanged.'
                : 'New service rejected.',
          ),
          backgroundColor: approve ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Service approval failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showDetails(
      BuildContext context,
      String serviceId,
      Map<String, dynamic> service,
      bool isEdit,
      ) async {
    final rawPending = service['pendingChanges'];

    final pending = rawPending is Map
        ? Map<String, dynamic>.from(rawPending)
        : <String, dynamic>{};

    await showDialog(
      context: context,
      builder: (dialogContext) {
        bool processing = false;

        return StatefulBuilder(
          builder: (context, setState) {
            Future<void> action(bool approve) async {
              setState(() => processing = true);

              await _processService(
                context: dialogContext,
                serviceId: serviceId,
                service: service,
                isEdit: isEdit,
                approve: approve,
              );

              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            }

            return AlertDialog(
              title: Text(
                isEdit ? 'Review Service Changes' : 'Review New Service',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: 430,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isEdit) ...[
                        const Text(
                          'CURRENT PUBLISHED DETAILS',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _detail('Name', service['name']),
                        _detail('Type', service['type']),
                        _detail('Description', service['description']),
                        _detail('Charge', service['charge']),
                        _detail('Address', service['address']),
                        _detail('City', service['city']),
                        _detail('Image', service['imageUrl']),
                        const Divider(height: 28),
                        const Text(
                          'REQUESTED NEW DETAILS',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: purple,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _detail('Name', pending['name']),
                        _detail('Type', pending['type']),
                        _detail('Description', pending['description']),
                        _detail('Charge', pending['charge']),
                        _detail('Address', pending['address']),
                        _detail('City', pending['city']),
                        _detail('Image', pending['imageUrl']),
                      ] else ...[
                        _detail('Business', service['businessName']),
                        _detail('Service Name', service['name']),
                        _detail('Service Type', service['type']),
                        _detail('Description', service['description']),
                        _detail('Charge', service['charge']),
                        _detail('Address', service['address']),
                        _detail('City', service['city']),
                        _detail('Image', service['imageUrl']),
                        _detail('Provider ID', service['providerId']),
                        _detail('Submitted', _date(service['createdAt'])),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: processing
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Close'),
                ),
                TextButton(
                  onPressed: processing ? null : () => action(false),
                  child: const Text(
                    'Reject',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
                ElevatedButton(
                  onPressed: processing ? null : () => action(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purple,
                    foregroundColor: Colors.white,
                  ),
                  child: processing
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text('Approve'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _requestCard(
      BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> document,
      bool isEdit,
      ) {
    final service = document.data();

    final pending = service['pendingChanges'] is Map
        ? service['pendingChanges'] as Map
        : <String, dynamic>{};

    final displayName = isEdit
        ? (pending['name'] ?? service['name'] ?? 'Service')
        : (service['name'] ?? 'Service');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          backgroundColor: purple.withOpacity(0.10),
          child: Icon(
            isEdit ? Icons.edit_outlined : Icons.add_business_outlined,
            color: purple,
          ),
        ),
        title: Text(
          displayName.toString(),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${service['type'] ?? 'Service'} • '
                '${isEdit ? 'Edit request' : 'New service'}\n'
                'Provider: ${service['providerId'] ?? 'Unknown'}',
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _showDetails(
          context,
          document.id,
          service,
          isEdit,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ref =
    FirebaseFirestore.instance.collection('providerServices');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Review service submissions from providers.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 16),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: ref
              .where('verificationStatus', isEqualTo: 'pending')
              .snapshots(),
          builder: (context, newSnapshot) {
            if (newSnapshot.hasError) {
              return Text('New service error: ${newSnapshot.error}');
            }

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: ref
                  .where('hasPendingChanges', isEqualTo: true)
                  .snapshots(),
              builder: (context, editSnapshot) {
                if (editSnapshot.hasError) {
                  return Text('Edit request error: ${editSnapshot.error}');
                }

                if (!newSnapshot.hasData || !editSnapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final newServices = newSnapshot.data!.docs
                    .where((d) => d.data()['role'] == 'service_provider')
                    .toList();

                final editServices = editSnapshot.data!.docs
                    .where((d) => d.data()['role'] == 'service_provider')
                    .toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New Services (${newServices.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (newServices.isEmpty)
                      const Text('No new service requests.')
                    else
                      ...newServices.map(
                            (doc) => _requestCard(context, doc, false),
                      ),
                    const Divider(height: 30),
                    Text(
                      'Edited Services (${editServices.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (editServices.isEmpty)
                      const Text('No edit requests.')
                    else
                      ...editServices.map(
                            (doc) => _requestCard(context, doc, true),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}

// ============================================================
// ALL USERS
// ============================================================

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


// ============================================================
// ADMIN ROLE COUNTS
// ============================================================

class _AdminRoleSummaryCards extends StatelessWidget {
  const _AdminRoleSummaryCards();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth >= 680
            ? (constraints.maxWidth - 24) / 3
            : (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _AdminRoleCountCard(
              role: 'pet_owner',
              label: 'Pet Owners',
              icon: Icons.pets,
              color: const Color(0xFF2878D0),
              width: cardWidth,
            ),
            _AdminRoleCountCard(
              role: 'veterinarian',
              label: 'Veterinarians',
              icon: Icons.medical_services_outlined,
              color: const Color(0xFF7548C8),
              width: cardWidth,
            ),
            _AdminRoleCountCard(
              role: 'service_provider',
              label: 'Service Providers',
              icon: Icons.content_cut,
              color: const Color(0xFF26965A),
              width: cardWidth,
            ),
          ],
        );
      },
    );
  }
}

class _AdminRoleCountCard extends StatelessWidget {
  final String role;
  final String label;
  final IconData icon;
  final Color color;
  final double width;

  const _AdminRoleCountCard({
    required this.role,
    required this.label,
    required this.icon,
    required this.color,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: role)
        .snapshots();

    return SizedBox(
      width: width,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          final count = snapshot.data?.docs.length ?? 0;

          return Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color.withOpacity(0.12),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$count registered',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
