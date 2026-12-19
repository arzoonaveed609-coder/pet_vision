
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/screens/pet_owner/my_request_screen.dart';
import 'package:pet_vision/screens/vet_finder/find_vet_screen.dart';

const _servicePurple = Color(0xFF7044D5);

class PetOwnerMarketplaceScreen extends StatelessWidget {
  final int initialIndex;

  const PetOwnerMarketplaceScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialIndex,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Veterinary & Pet Services'),
          actions: [
            IconButton(
              tooltip: 'My requests',
              icon: const Icon(Icons.receipt_long),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyRequestsScreen(),
                  ),
                );
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.medical_services_outlined),
                text: 'Find a Vet',
              ),
              Tab(
                icon: Icon(Icons.content_cut),
                text: 'Grooming & Boarding',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            FindVetScreen(embedded: true),
            _ServiceDirectory(),
          ],
        ),
      ),
    );
  }
}

class _ServiceDirectory extends StatelessWidget {
  const _ServiceDirectory();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('providerServices')
          .where('available', isEqualTo: true)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Text('Could not load services: ${snap.error}'),
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final docs = snap.data!.docs;

        if (docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No grooming or boarding providers are listed yet. '
                    'Please check again later.',
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF9677E5),
                    _servicePurple,
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.pets,
                    color: Colors.white,
                    size: 38,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Professional Grooming & Boarding\n'
                          'Find trusted pet-care providers and request a booking.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ...docs.map((d) {
              final s = d.data();
              final boarding = '${s['type'] ?? ''}'
                  .toLowerCase()
                  .contains('board');

              return Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CircleAvatar(
                    radius: 27,
                    backgroundColor: const Color(0xFFF0EAFE),
                    child: Icon(
                      boarding
                          ? Icons.hotel_outlined
                          : Icons.content_cut,
                      color: _servicePurple,
                    ),
                  ),
                  title: Text(
                    '${s['name'] ?? 'Pet Care Service'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    '${s['type'] ?? 'Service'} • '
                        'Rs. ${s['charge'] ?? 'Ask provider'}\n'
                        '${s['description'] ?? 'Professional pet care'}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ServiceProviderDetailScreen(
                          serviceId: d.id,
                          service: s,
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class ServiceProviderDetailScreen extends StatelessWidget {
  final String serviceId;
  final Map<String, dynamic> service;

  const ServiceProviderDetailScreen({
    super.key,
    required this.serviceId,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final providerId = '${service['providerId'] ?? ''}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Provider Profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: const Color(0xFFF0EAFE),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.storefront_outlined,
              size: 76,
              color: _servicePurple,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '${service['name'] ?? 'Pet Care Provider'}',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.star,
                color: Colors.amber,
              ),
              Text(
                ' ${service['rating'] ?? 'New'} '
                    '(${service['reviewCount'] ?? 0} reviews)',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '${service['type'] ?? 'Pet service'}',
            style: const TextStyle(
              color: _servicePurple,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${service['description'] ?? 'Service details are provided by the registered provider.'}',
          ),
          const SizedBox(height: 14),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.payments_outlined,
              color: _servicePurple,
            ),
            title: Text(
              'Rs. ${service['charge'] ?? 'Price on request'}',
            ),
            subtitle: const Text(
              'Service charge as listed by provider',
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.location_on_outlined,
              color: _servicePurple,
            ),
            title: Text(
              '${service['address'] ?? service['city'] ?? 'Location not provided'}',
            ),
          ),
          if (providerId.isNotEmpty)
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('serviceReviews')
                  .where('serviceId', isEqualTo: serviceId)
                  .limit(10)
                  .snapshots(),
              builder: (context, snap) {
                if (!snap.hasData || snap.data!.docs.isEmpty) {
                  return const SizedBox.shrink();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    const Text(
                      'Recent Reviews',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    ...snap.data!.docs.map((r) {
                      return ListTile(
                        leading: const Icon(
                          Icons.account_circle_outlined,
                        ),
                        title: Text(
                          '${r.data()['review'] ?? ''}',
                        ),
                        subtitle: Text(
                          '${r.data()['rating'] ?? ''}/5 stars',
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          const SizedBox(height: 22),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ServiceBookingScreen(
                      serviceId: serviceId,
                      service: service,
                    ),
                  ),
                );
              },
              child: const Text('Book Appointment'),
            ),
          ),
        ],
      ),
    );
  }
}

class ServiceBookingScreen extends StatefulWidget {
  final String serviceId;
  final Map<String, dynamic> service;

  const ServiceBookingScreen({
    super.key,
    required this.serviceId,
    required this.service,
  });

  @override
  State<ServiceBookingScreen> createState() =>
      _ServiceBookingScreenState();
}

class _ServiceBookingScreenState extends State<ServiceBookingScreen> {
  String? _petId;

  DateTime _date = DateTime.now().add(
    const Duration(days: 1),
  );

  TimeOfDay _time = const TimeOfDay(
    hour: 10,
    minute: 0,
  );

  final _notes = TextEditingController();

  bool _saving = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please sign in first.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Appointment'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('pets')
            .where('ownerId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final pets = snap.data!.docs;

          if (pets.isEmpty) {
            return const Center(
              child: Text(
                'Please add a pet profile before booking.',
              ),
            );
          }

          _petId ??= pets.first.id;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${widget.service['name'] ?? 'Pet Service'}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 18),
              const Text(
                'Select Pet',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _petId,
                items: pets.map((p) {
                  return DropdownMenuItem<String>(
                    value: p.id,
                    child: Text(
                      '${p.data()['name'] ?? 'Pet'} '
                          '(${p.data()['type'] ?? ''})',
                    ),
                  );
                }).toList(),
                onChanged: (v) {
                  setState(() {
                    _petId = v;
                  });
                },
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.pets),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Select Date',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.calendar_month,
                  color: _servicePurple,
                ),
                title: Text(
                  '${_date.day}/${_date.month}/${_date.year}',
                ),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(
                      const Duration(days: 365),
                    ),
                  );

                  if (d != null && mounted) {
                    setState(() {
                      _date = d;
                    });
                  }
                },
              ),
              const Text(
                'Select Time',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.access_time,
                  color: _servicePurple,
                ),
                title: Text(_time.format(context)),
                trailing: const Icon(Icons.schedule),
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: _time,
                  );

                  if (t != null && mounted) {
                    setState(() {
                      _time = t;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notes,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Additional Notes (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _saving
                      ? null
                      : () {
                    final selectedPet = pets.firstWhere(
                          (p) => p.id == _petId,
                    );

                    _submit(selectedPet.data());
                  },
                  child: _saving
                      ? const CircularProgressIndicator()
                      : const Text('Check Availability & Book'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _submit(Map<String, dynamic> pet) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || _petId == null) return;

    setState(() {
      _saving = true;
    });

    try {
      final date = DateTime(
        _date.year,
        _date.month,
        _date.day,
        _time.hour,
        _time.minute,
      );

      final ref = await FirebaseFirestore.instance
          .collection('serviceBookings')
          .add({
        'ownerId': user.uid,
        'ownerName': user.displayName ?? user.email ?? 'Pet Owner',
        'providerId': widget.service['providerId'] ?? '',
        'serviceId': widget.serviceId,
        'serviceName': widget.service['name'] ?? 'Pet service',
        'serviceType': widget.service['type'] ?? 'Grooming',
        'petId': _petId,
        'petName': pet['name'] ?? 'Pet',
        'petType': pet['type'] ?? '',
        'charge': widget.service['charge'],
        'scheduledAt': Timestamp.fromDate(date),
        'timeSlot': _time.format(context),
        'notes': _notes.text.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ServiceBookingStatusScreen(
            bookingId: ref.id,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Booking failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }
}

class ServiceBookingStatusScreen extends StatelessWidget {
  final String bookingId;

  const ServiceBookingStatusScreen({
    super.key,
    required this.bookingId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Status'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('serviceBookings')
            .doc(bookingId)
            .snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!snap.data!.exists) {
            return const Center(
              child: Text('Booking not found.'),
            );
          }

          final b = snap.data!.data()!;
          final status = '${b['status'] ?? 'pending'}';

          final accepted = status.toLowerCase() == 'accepted' ||
              status.toLowerCase() == 'confirmed';

          final date = b['scheduledAt'] is Timestamp
              ? (b['scheduledAt'] as Timestamp).toDate()
              : null;

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Icon(
                  accepted
                      ? Icons.check_circle
                      : Icons.hourglass_top,
                  color: accepted
                      ? Colors.green
                      : _servicePurple,
                  size: 90,
                ),
                const SizedBox(height: 20),
                Text(
                  accepted
                      ? 'Booking Accepted'
                      : 'Booking Pending',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  accepted
                      ? 'Your appointment has been confirmed.'
                      : 'Your booking request has been sent to the provider.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Card(
                  child: ListTile(
                    title: Text(
                      '${b['serviceName'] ?? 'Service'}',
                    ),
                    subtitle: Text(
                      '${b['petName'] ?? 'Pet'} • '
                          '${date?.toLocal() ?? 'Date pending'}\n'
                          '${b['timeSlot'] ?? ''}',
                    ),
                    isThreeLine: true,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.popUntil(
                        context,
                            (r) => r.isFirst,
                      );
                    },
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
