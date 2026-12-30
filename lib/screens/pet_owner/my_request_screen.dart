
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:pet_vision/models/vaccination_model.dart';
import 'package:pet_vision/models/appointment_model.dart';
import 'package:pet_vision/screens/vet_finder/appointment_flow_screens.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/vaccination/vaccination_screens.dart';
import 'package:pet_vision/screens/vaccination/vaccination_reports_screen.dart';

class MyRequestsScreen extends StatelessWidget {
  final int initialTab;

  const MyRequestsScreen({
    super.key,
    this.initialTab = 0,
  });

  Widget _list(
      String collection,
      Widget Function(String, Map<String, dynamic>) tile,
      ) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection(collection)
          .where(
        'ownerId',
        isEqualTo: FirebaseAuth.instance.currentUser?.uid,
      )
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Text('Could not load: ${snap.error}'),
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snap.data!.docs.isEmpty) {
          return const Center(
            child: Text('No requests yet.'),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: snap.data!.docs
              .map((d) => Card(child: tile(d.id, d.data())))
              .toList(),
        );
      },
    );
  }

  Future<void> _showBookingActions(
      BuildContext context,
      String bookingId,
      Map<String, dynamic> booking,
      ) async {
    final status =
    '${booking['status'] ?? 'pending'}'.toLowerCase();

    final alreadyReviewed =
        booking['reviewSubmitted'] == true;

    final canReview =
        status == 'completed' && !alreadyReviewed;

    final rating = ValueNotifier<int>(5);
    final review = TextEditingController();

    bool submitting = false;

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) {
          return StatefulBuilder(
            builder: (ctx, setSheetState) {
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${booking['serviceName'] ?? 'Service'}',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Status: ${booking['status'] ?? 'pending'}',
                    ),
                    const SizedBox(height: 16),

                    if (canReview) ...[
                      const Text(
                        'Rate & Review',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),

                      ValueListenableBuilder<int>(
                        valueListenable: rating,
                        builder: (context, value, child) {
                          return Row(
                            children: List.generate(
                              5,
                                  (index) {
                                return IconButton(
                                  onPressed: submitting
                                      ? null
                                      : () {
                                    rating.value = index + 1;
                                  },
                                  icon: Icon(
                                    index < value
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: Colors.amber,
                                    size: 30,
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 8),

                      TextField(
                        controller: review,
                        enabled: !submitting,
                        maxLines: 3,
                        maxLength: 500,
                        decoration: const InputDecoration(
                          labelText: 'Write your review',
                          hintText:
                          'Share your service experience...',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: submitting
                              ? null
                              : () async {
                            final reviewText =
                            review.text.trim();

                            if (reviewText.isEmpty) {
                              ScaffoldMessenger.of(ctx)
                                  .showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please write your review.',
                                  ),
                                ),
                              );
                              return;
                            }

                            final user = FirebaseAuth
                                .instance.currentUser;

                            if (user == null) {
                              ScaffoldMessenger.of(ctx)
                                  .showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please login again.',
                                  ),
                                ),
                              );
                              return;
                            }

                            setSheetState(() {
                              submitting = true;
                            });

                            try {
                              final db =
                                  FirebaseFirestore.instance;

                              final bookingRef = db
                                  .collection('serviceBookings')
                                  .doc(bookingId);

                              final reviewRef = db
                                  .collection('serviceReviews')
                                  .doc(bookingId);

                              await db.runTransaction(
                                    (transaction) async {
                                  final bookingSnapshot =
                                  await transaction.get(
                                    bookingRef,
                                  );

                                  if (!bookingSnapshot.exists) {
                                    throw Exception(
                                      'Booking not found.',
                                    );
                                  }

                                  final bookingData =
                                  bookingSnapshot.data()!;

                                  if (bookingData['ownerId'] !=
                                      user.uid) {
                                    throw Exception(
                                      'You cannot review this booking.',
                                    );
                                  }

                                  final latestStatus =
                                  '${bookingData['status'] ?? ''}'
                                      .toLowerCase();

                                  if (latestStatus != 'completed') {
                                    throw Exception(
                                      'Review is available after booking completion.',
                                    );
                                  }

                                  if (bookingData[
                                  'reviewSubmitted'] ==
                                      true) {
                                    throw Exception(
                                      'Review already submitted.',
                                    );
                                  }

                                  final existingReview =
                                  await transaction.get(
                                    reviewRef,
                                  );

                                  if (existingReview.exists) {
                                    throw Exception(
                                      'A review already exists for this booking.',
                                    );
                                  }

                                  transaction.set(
                                    reviewRef,
                                    {
                                      'ownerId': user.uid,
                                      'bookingId': bookingId,
                                      'serviceId':
                                      bookingData['serviceId'],
                                      'providerId':
                                      bookingData['providerId'],
                                      'serviceName':
                                      bookingData['serviceName'],
                                      'rating': rating.value,
                                      'review': reviewText,
                                      'createdAt': FieldValue
                                          .serverTimestamp(),
                                    },
                                  );

                                  transaction.update(
                                    bookingRef,
                                    {
                                      'reviewSubmitted': true,
                                      'reviewId': bookingId,
                                      'reviewedAt': FieldValue
                                          .serverTimestamp(),
                                    },
                                  );
                                },
                              );

                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                              }

                              if (context.mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Thank you for your review.',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx)
                                    .showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Could not submit review: $e',
                                    ),
                                  ),
                                );
                              }
                            } finally {
                              if (ctx.mounted) {
                                setSheetState(() {
                                  submitting = false;
                                });
                              }
                            }
                          },
                          child: submitting
                              ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : const Text('Submit Review'),
                        ),
                      ),
                    ] else if (alreadyReviewed) ...[
                      const Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'You have already reviewed this service.',
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      const Text(
                        'You can submit a review after the provider completes your booking.',
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      );
    } finally {
      rating.dispose();
      review.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,

      // Selected tab is received from FindVetScreen.
      initialIndex: initialTab.clamp(0, 2),

      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Requests'),
          bottom: const TabBar(
            isScrollable: false,
            indicatorSize: TabBarIndicatorSize.tab,
            labelPadding: EdgeInsets.zero,
            tabs: [
              Tab(
                icon: Icon(Icons.calendar_month),
                text: 'Appointments',
              ),
              Tab(
                icon: Icon(Icons.event_available),
                text: 'Bookings',
              ),
              Tab(
                icon: Icon(Icons.vaccines),
                text: 'Vaccination',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // ============================================
            // APPOINTMENTS
            // ============================================

            _list('appointments', (id, data) {
              final a = AppointmentModel.fromMap(id, data);

              final when = a.date == null
                  ? ''
                  : '\n${fmtDateShort(a.date!)} • '
                  '${data['timeSlot'] ?? fmtClock(a.date!)}';

              return ListTile(
                title: Text(
                  '${a.petName} with ${a.veterinarianName}',
                ),
                subtitle: Text('${a.reason}$when'),
                isThreeLine: when.isNotEmpty,
                trailing: StatusChip(
                  label: statusLabel(a.status),
                  color: statusColor(a.status),
                ),
                onTap: () => openAppointment(
                  context,
                  id,
                  a.status,
                ),
              );
            }),

            // ============================================
            // BOOKINGS
            // ============================================

            _list('serviceBookings', (id, b) {
              return ListTile(
                title: Text(
                  '${b['serviceName'] ?? 'Service'}',
                ),
                subtitle: Text(
                  '${b['petName'] ?? 'Pet'} • '
                      '${b['timeSlot'] ?? 'Time pending'}',
                ),
                isThreeLine: true,
                trailing: Text(
                  '${b['status'] ?? 'pending'}',
                ),
                onTap: () => _showBookingActions(
                  context,
                  id,
                  b,
                ),
              );
            }),

            // ============================================
            // VACCINATION
            // ============================================

            const _VaccinationTab(),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// VACCINATION TAB
// =====================================================

class _VaccinationTab extends StatelessWidget {
  const _VaccinationTab();

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Center(
        child: Text('Please login first.'),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('pets')
          .where('ownerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Text(
              'Could not load pets: ${snap.error}',
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final pets = snap.data!.docs;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Veterinarian Recommendations',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Vaccines recommended by your veterinarian will appear here.',
            ),
            const SizedBox(height: 12),

            // Recommendations sent by the veterinarian
            _OwnerVaccinationRecommendations(ownerId: uid),

            const SizedBox(height: 20),

            const Text(
              'Vaccination Management',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Select your pet to manage vaccination records and reports.',
            ),
            const SizedBox(height: 16),

            if (pets.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.pets,
                      size: 55,
                      color: Colors.deepPurple,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No pets added yet.',
                      style: TextStyle(fontSize: 16),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Add a pet to manage its vaccinations.',
                    ),
                  ],
                ),
              )
            else
              for (final pet in pets)
                _VaccinationPetCard(
                  petId: pet.id,
                  petData: pet.data(),
                ),
          ],
        );
      },
    );
  }
}

// =====================================================
// VACCINATION RECOMMENDATIONS SENT BY VETERINARIAN
// =====================================================

class _OwnerVaccinationRecommendations
    extends StatelessWidget {
  final String ownerId;

  const _OwnerVaccinationRecommendations({
    required this.ownerId,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('vaccinationRecommendations')
          .where('ownerId', isEqualTo: ownerId)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Text(
            'Could not load recommendations: ${snap.error}',
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final docs = snap.data!.docs.toList();

        docs.sort((a, b) {
          final aDate =
              (a.data()['createdAt'] as Timestamp?)?.toDate() ??
                  DateTime(2000);

          final bDate =
              (b.data()['createdAt'] as Timestamp?)?.toDate() ??
                  DateTime(2000);

          return bDate.compareTo(aDate);
        });

        if (docs.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: const [
                  Icon(
                    Icons.info_outline,
                    color: Colors.deepPurple,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No vaccination recommendations received yet.',
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: docs.map((doc) {
            return _RecommendationCard(
              recommendationId: doc.id,
              data: doc.data(),
            );
          }).toList(),
        );
      },
    );
  }
}

// =====================================================
// RECOMMENDATION CARD
// =====================================================

class _RecommendationCard extends StatefulWidget {
  final String recommendationId;
  final Map<String, dynamic> data;

  const _RecommendationCard({
    required this.recommendationId,
    required this.data,
  });

  @override
  State<_RecommendationCard> createState() =>
      _RecommendationCardState();
}

class _RecommendationCardState
    extends State<_RecommendationCard> {
  bool _saving = false;

  Future<void> _addToSchedule() async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      final data = widget.data;
      final dateValue = data['recommendedDate'];

      if (dateValue is! Timestamp) {
        throw Exception(
          'Recommendation date is missing or invalid.',
        );
      }

      final petId = '${data['petId'] ?? ''}';
      final petName = '${data['petName'] ?? 'Pet'}';
      final vaccine = '${data['vaccine'] ?? ''}';

      if (petId.isEmpty || vaccine.trim().isEmpty) {
        throw Exception(
          'Pet or vaccine information is missing.',
        );
      }

      final notes =
      'Recommended by veterinarian: '
          '${data['notes'] ?? ''}'.trim();

      await VaccinationService.add(
        petId: petId,
        petName: petName,
        vaccine: vaccine,
        date: dateValue.toDate(),
        notes: notes,
      );

      await FirebaseFirestore.instance
          .collection('vaccinationRecommendations')
          .doc(widget.recommendationId)
          .update({
        'status': 'scheduled',
        'scheduledAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Added to your vaccination schedule.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not add vaccine: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;

    final vaccine = '${data['vaccine'] ?? 'Vaccine'}';
    final petName = '${data['petName'] ?? 'Pet'}';
    final vetName =
        '${data['veterinarianName'] ?? 'Your veterinarian'}';
    final notes = '${data['notes'] ?? ''}';
    final status = '${data['status'] ?? 'pending'}';

    final dateValue = data['recommendedDate'];

    final recommendedDate = dateValue is Timestamp
        ? dateValue.toDate()
        : null;

    final alreadyScheduled = status == 'scheduled';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(
          color: Color(0xFFE8E3F2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.vaccines,
                  color: Colors.deepPurple,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    vaccine,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  alreadyScheduled ? 'Scheduled' : 'New',
                  style: TextStyle(
                    color: alreadyScheduled
                        ? Colors.green
                        : Colors.deepPurple,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Pet: $petName'),
            Text('Recommended by: $vetName'),

            if (recommendedDate != null)
              Text(
                'Recommended date: '
                    '${recommendedDate.day}/'
                    '${recommendedDate.month}/'
                    '${recommendedDate.year}',
              ),

            if (notes.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Vet notes: $notes'),
            ],

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: alreadyScheduled || _saving
                    ? null
                    : _addToSchedule,
                icon: _saving
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Icon(Icons.calendar_month),
                label: Text(
                  alreadyScheduled
                      ? 'Added to Vaccination Schedule'
                      : 'Add to Vaccination Schedule',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// PET CARD WITH VACCINATION AND REPORT OPTIONS
// =====================================================

class _VaccinationPetCard extends StatelessWidget {
  final String petId;
  final Map<String, dynamic> petData;

  const _VaccinationPetCard({
    required this.petId,
    required this.petData,
  });

  @override
  Widget build(BuildContext context) {
    final petName = '${petData['name'] ?? 'Pet'}';
    final petType = '${petData['type'] ?? ''}';
    final breed = '${petData['breed'] ?? ''}';

    final details = [petType, breed]
        .where((value) => value.trim().isNotEmpty)
        .join(' • ');

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: Color(0xFFE8E3F2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFEDE7F8),
                  child: Icon(
                    Icons.pets,
                    color: Colors.deepPurple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        petName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (details.isNotEmpty)
                        Text(
                          details,
                          style: const TextStyle(
                            color: Colors.black54,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.vaccines),
                label: const Text('Vaccination Schedule'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VaccinationScheduleScreen(
                        petId: petId,
                      ),
                    ),
                  );
                },
              ),
            ),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.bar_chart),
                label: const Text('Vaccination Reports'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReportsScreen(
                        petId: petId,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
