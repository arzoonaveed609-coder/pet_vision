
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:pet_vision/models/vet_info.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/vet_finder/book_appointment_screen.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

// ==================================================
// AVAILABLE VET SLOT MODEL
// ==================================================

class _AvailableVetSlot {
  final String id;
  final DateTime dateTime;
  final String timeSlot;

  const _AvailableVetSlot({
    required this.id,
    required this.dateTime,
    required this.timeSlot,
  });

  String get dateLabel {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final today = DateTime.now();

    final date = DateTime(
      dateTime.year,
      dateTime.month,
      dateTime.day,
    );

    final currentDay = DateTime(
      today.year,
      today.month,
      today.day,
    );

    if (date.year == currentDay.year &&
        date.month == currentDay.month &&
        date.day == currentDay.day) {
      return 'Today';
    }

    final tomorrow = currentDay.add(
      const Duration(days: 1),
    );

    if (date.year == tomorrow.year &&
        date.month == tomorrow.month &&
        date.day == tomorrow.day) {
      return 'Tomorrow';
    }

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

// ==================================================
// VET PROFILE SCREEN
// ==================================================

class VetProfileScreen extends StatefulWidget {
  final VetInfo vet;

  const VetProfileScreen({
    super.key,
    required this.vet,
  });

  @override
  State<VetProfileScreen> createState() =>
      _VetProfileScreenState();
}

class _VetProfileScreenState extends State<VetProfileScreen> {
  String? _selectedSlotId;

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // ==================================================
  // FIRESTORE SLOT STREAM
  // ==================================================


  Stream<QuerySnapshot<Map<String, dynamic>>> _slotsStream() {
    return _firestore
        .collection('vetSlots')
        .where(
      'veterinarianId',
      isEqualTo: widget.vet.id,
    )
        .where(
      'status',
      isEqualTo: 'available',
    )
        .snapshots();
  }


  // ==================================================
  // PARSE AVAILABLE FUTURE SLOTS
  // ==================================================

  List<_AvailableVetSlot> _parseAvailableSlots(
      QuerySnapshot<Map<String, dynamic>> snapshot,
      ) {
    final now = DateTime.now();

    final slots = <_AvailableVetSlot>[];

    for (final doc in snapshot.docs) {
      final data = doc.data();

      if (data['status'] != 'available') {
        continue;
      }

      final timestamp = data['slotTime'];

      if (timestamp is! Timestamp) {
        continue;
      }

      final dateTime = timestamp.toDate();

      if (!dateTime.isAfter(now)) {
        continue;
      }

      slots.add(
        _AvailableVetSlot(
          id: doc.id,
          dateTime: dateTime,
          timeSlot: (data['timeSlot'] ?? '').toString(),
        ),
      );
    }

    slots.sort(
          (a, b) => a.dateTime.compareTo(b.dateTime),
    );

    return slots;
  }

  // ==================================================
  // BUILD
  // ==================================================

  @override
  Widget build(BuildContext context) {
    final v = widget.vet;

    return Scaffold(
      backgroundColor: const Color(0xFFF4FAFA),

      appBar: AppBar(
        backgroundColor: const Color(0xFFF4FAFA),
        centerTitle: true,
        title: const Text(
          'Vet Profile',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _slotsStream(),

        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _profileInformation(v),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Unable to load available slots.\n'
                          '${snapshot.error}',
                    ),
                  ),
                ),
              ],
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final slots = _parseAvailableSlots(
            snapshot.data!,
          );

          // Reset selection if selected slot is no longer available.
          if (_selectedSlotId != null &&
              !slots.any(
                    (slot) => slot.id == _selectedSlotId,
              )) {
            _selectedSlotId = null;
          }

          final selectedSlots = slots.where(
                (slot) => slot.id == _selectedSlotId,
          );

          final selectedSlot = selectedSlots.isEmpty
              ? null
              : selectedSlots.first;

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              20,
              4,
              20,
              24,
            ),

            children: [
              // VETERINARIAN INFORMATION

              _profileInformation(v),

              const SizedBox(height: 20),

              // AVAILABLE SLOTS HEADING

              const Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    color: pvTeal,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Available Slots',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              if (slots.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.event_busy,
                        color: pvTeal,
                      ),
                      title: Text(
                        'No available appointment slots right now.',
                      ),
                      subtitle: Text(
                        'Please check again later.',
                      ),
                    ),
                  ),
                )
              else ...[
                const Text(
                  'Select one of the times published by this veterinarian:',
                  style: TextStyle(fontSize: 13),
                ),

                const SizedBox(height: 10),

                // FIRESTORE SLOT GRID

                GridView.builder(
                  itemCount: slots.length,
                  shrinkWrap: true,
                  physics:
                  const NeverScrollableScrollPhysics(),

                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.3,
                  ),

                  itemBuilder: (context, index) {
                    final slot = slots[index];

                    final selected =
                        _selectedSlotId == slot.id;

                    final displayedTime =
                    slot.timeSlot.isNotEmpty
                        ? slot.timeSlot
                        : TimeOfDay.fromDateTime(
                      slot.dateTime,
                    ).format(context);

                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedSlotId = slot.id;
                        });
                      },

                      borderRadius:
                      BorderRadius.circular(12),

                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(8),

                        decoration: BoxDecoration(
                          color: selected
                              ? pvTeal
                              : Colors.white,

                          borderRadius:
                          BorderRadius.circular(12),

                          border: Border.all(
                            color: selected
                                ? pvTeal
                                : const Color(0xFFD5E3E4),
                          ),
                        ),

                        child: Column(
                          mainAxisAlignment:
                          MainAxisAlignment.center,

                          children: [
                            Text(
                              slot.dateLabel,
                              style: TextStyle(
                                fontSize: 12,
                                color: selected
                                    ? Colors.white
                                    : pvInk,
                              ),
                            ),

                            const SizedBox(height: 3),

                            Text(
                              displayedTime,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? Colors.white
                                    : pvInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 10),

                if (selectedSlot != null)
                  const Text(
                    'Appointment time selected.',
                    style: TextStyle(
                      color: pvTeal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],

              const SizedBox(height: 20),

              // BOOK APPOINTMENT BUTTON

              PvButton(
                label: 'Book Appointment',
                color: pvTeal,

                onPressed: selectedSlot == null
                    ? null
                    : () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          BookAppointmentScreen(
                            vet: v,

                            // Updated constructor arguments
                            slotId: selectedSlot.id,
                            slotTime: selectedSlot.dateTime,
                            timeSlot: selectedSlot.timeSlot,
                          ),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  // ==================================================
  // VETERINARIAN PROFILE INFORMATION
  // ==================================================

  Widget _profileInformation(VetInfo v) {
    return Column(
      children: [
        Center(
          child: VetAvatar(
            url: v.photoUrl,
            radius: 62,
            verified: true,
          ),
        ),

        const SizedBox(height: 14),

        Center(
          child: Text(
            v.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: pvInk,
            ),
          ),
        ),

        Center(
          child: Text(
            v.clinic,
            style: const TextStyle(
              color: pvTeal,
              fontSize: 16,
            ),
          ),
        ),

        const SizedBox(height: 8),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.star,
              color: Color(0xFFF5B301),
            ),

            const SizedBox(width: 4),

            Text(
              v.ratingText,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),

        if (v.distanceKm != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.location_on,
                color: Colors.black45,
                size: 20,
              ),

              Text(
                '${v.distanceKm!.toStringAsFixed(1)} km',
              ),
            ],
          ),

        const SizedBox(height: 16),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),

          decoration: BoxDecoration(
            color: pvTealSoft,
            borderRadius: BorderRadius.circular(14),
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'Qualification: ',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    TextSpan(
                      text: v.qualification,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 4),

              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'Experience: ',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    TextSpan(
                      text: v.experienceText,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
