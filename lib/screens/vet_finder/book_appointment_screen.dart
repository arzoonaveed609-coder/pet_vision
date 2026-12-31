
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:pet_vision/models/vet_info.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/vet_finder/appointment_flow_screens.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

const visitReasons = [
'Checkup',
'Vaccination',
'Skin issue',
'Injury',
'Digestive issue',
'Dental care',
'Other',
];

class BookAppointmentScreen extends StatefulWidget {
final VetInfo vet;
final String slotId;
final DateTime slotTime;
final String timeSlot;

const BookAppointmentScreen({
super.key,
required this.vet,
required this.slotId,
required this.slotTime,
required this.timeSlot,
});

@override
State<BookAppointmentScreen> createState() =>
_BookAppointmentScreenState();
}

class _BookAppointmentScreenState
extends State<BookAppointmentScreen> {
  String? _petId;
  String? _petName;
  String? _petType;
  String? _reason;

  bool _saving = false;

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  Future<void> _pickPet(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> pets,) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) =>
          SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final pet in pets)
                  ListTile(
                    leading: PetAvatar(
                      url: '${pet.data()['imageUrl'] ?? ''}',
                      radius: 22,
                    ),
                    title: Text(
                      '${pet.data()['name'] ?? 'Pet'} '
                          '(${pet.data()['type'] ?? 'Pet'})',
                    ),
                    onTap: () => Navigator.pop(ctx, pet.id),
                  ),
              ],
            ),
          ),
    );

    if (id == null || !mounted) return;

    final data = pets.firstWhere((pet) => pet.id == id).data();

    setState(() {
      _petId = id;
      _petName = '${data['name'] ?? 'Pet'}';
      _petType = '${data['type'] ?? 'Pet'}';
    });
  }

  Future<void> _pickReason() async {
    final selectedReason = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) =>
          SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final reason in visitReasons)
                  ListTile(
                    leading: const Icon(
                      Icons.medical_services_outlined,
                      color: pvTeal,
                    ),
                    title: Text(reason),
                    onTap: () => Navigator.pop(ctx, reason),
                  ),
              ],
            ),
          ),
    );

    if (selectedReason == null || !mounted) return;

    if (selectedReason != 'Other') {
      setState(() => _reason = selectedReason);
      return;
    }

    final controller = TextEditingController();

    final typedReason = await showDialog<String>(
      context: context,
      builder: (ctx) =>
          AlertDialog(
            title: const Text('Visit reason'),
            content: TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Describe the reason',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () =>
                    Navigator.pop(
                      ctx,
                      controller.text.trim(),
                    ),
                child: const Text('OK'),
              ),
            ],
          ),
    );

    controller.dispose();

    if (typedReason != null &&
        typedReason.isNotEmpty &&
        mounted) {
      setState(() => _reason = typedReason);
    }
  }

  String _createAppointmentCode(DateTime date) {
    final datePart =
        '${date.year}'
        '${date.month.toString().padLeft(2, '0')}'
        '${date.day.toString().padLeft(2, '0')}';

    final randomPart =
    DateTime
        .now()
        .microsecondsSinceEpoch
        .toString()
        .substring(8);

    return '#APPT$datePart$randomPart';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  Future<void> _confirm() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      pvSnack(context, 'Please sign in before booking.');
      return;
    }

    if (_petId == null ||
        _reason == null ||
        _reason!.trim().isEmpty) {
      pvSnack(
        context,
        'Select your pet and visit reason.',
      );
      return;
    }

    if (!widget.slotTime.isAfter(DateTime.now())) {
      pvSnack(
        context,
        'This appointment time has already passed.',
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final slotRef = _firestore
          .collection('vetSlots')
          .doc(widget.slotId);

      final appointmentRef =
      _firestore.collection('appointments').doc();

      final notificationRef =
      _firestore.collection('notifications').doc();

      final patientAccessRef = _firestore
          .collection('vetPatientAccess')
          .doc('${widget.vet.id}_$_petId');

      final appointmentCode =
      _createAppointmentCode(widget.slotTime);

      await _firestore.runTransaction((transaction) async {
// 1. READ SLOT DOCUMENT.
        final slotSnapshot = await transaction.get(slotRef);

// 2. READ PATIENT ACCESS DOCUMENT BEFORE ANY WRITE.
        final patientAccessSnapshot =
        await transaction.get(patientAccessRef);

        if (!slotSnapshot.exists) {
          throw Exception(
            'This appointment slot no longer exists.',
          );
        }

        final slotData = slotSnapshot.data();

        if (slotData == null ||
            slotData['status'] != 'available') {
          throw Exception(
            'Sorry, this appointment slot has already been booked.',
          );
        }

        if (slotData['veterinarianId'] != widget.vet.id) {
          throw Exception(
            'This slot does not belong to the selected veterinarian.',
          );
        }

// Verify exact slot start timestamp.
        final savedTimestamp = slotData['slotTime'];

        if (savedTimestamp is! Timestamp ||
            savedTimestamp.millisecondsSinceEpoch !=
                widget.slotTime.millisecondsSinceEpoch) {
          throw Exception(
            'The selected appointment time has changed. Please select again.',
          );
        }

        final startDateTime = savedTimestamp.toDate();

        if (!startDateTime.isAfter(DateTime.now())) {
          throw Exception(
            'This appointment time has already passed.',
          );
        }

// Verify slot end timestamp.
        final savedEndTimestamp = slotData['endTime'];

        if (savedEndTimestamp is! Timestamp) {
          throw Exception(
            'This slot does not have an end time. Please select a newly published slot.',
          );
        }

        final endDateTime = savedEndTimestamp.toDate();

        if (!endDateTime.isAfter(startDateTime)) {
          throw Exception(
            'This appointment slot has an invalid time range.',
          );
        }

        final endTimeText =
        (slotData['endTimeSlot'] ??
            _formatTime(endDateTime))
            .toString();

        final timeRange =
        (slotData['timeRange'] ??
            '${widget.timeSlot} - $endTimeText')
            .toString();

// 3. PREPARE APPOINTMENT DOCUMENT.
        final appointmentData = <String, dynamic>{
// PET OWNER INFORMATION
          'ownerId': user.uid,
          'ownerName':
          user.displayName ?? user.email ?? 'Pet Owner',

// VETERINARIAN INFORMATION
          'veterinarianId': widget.vet.id,
          'veterinarianName': widget.vet.name,
          'clinicName': widget.vet.clinic,
          'vetPhotoUrl': widget.vet.photoUrl,

// PET INFORMATION
          'petId': _petId,
          'petName': _petName,
          'petType': _petType,

// APPOINTMENT DETAILS
          'reason': _reason,
          'slotId': widget.slotId,
          'appointmentDate': savedTimestamp,
          'endTime': savedEndTimestamp,
          'timeSlot': widget.timeSlot,
          'endTimeSlot': endTimeText,
          'timeRange': timeRange,

// BOOKING STATUS
          'appointmentCode': appointmentCode,
          'status': 'pending',

// TIMESTAMP
          'createdAt': FieldValue.serverTimestamp(),
        };

// 4. CREATE APPOINTMENT.
        transaction.set(
          appointmentRef,
          appointmentData,
        );

// 5. CREATE PATIENT ACCESS ONLY IF IT DOES NOT EXIST.
// Existing patient access documents will not be overwritten.
        if (!patientAccessSnapshot.exists) {
          transaction.set(
            patientAccessRef,
            {
              'veterinarianId': widget.vet.id,
              'ownerId': user.uid,
              'petId': _petId,
              'petName': _petName,
              'appointmentId': appointmentRef.id,
              'updatedAt': FieldValue.serverTimestamp(),
            },
          );
        }

// 6. RESERVE SELECTED SLOT.
        transaction.update(
          slotRef,
          {
            'status': 'booked',
            'bookedBy': user.uid,
            'appointmentId': appointmentRef.id,
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );

// 7. NOTIFY VETERINARIAN.
        transaction.set(
          notificationRef,
          {
            'recipientId': widget.vet.id,
            'recipientRole': 'veterinarian',

            'senderId': user.uid,
            'senderRole': 'pet_owner',

            'type': 'Appointment',
            'category': 'Appointment',
            'title': 'Your Available Slot Has Been Booked',

            'message':
            '${user.displayName ?? user.email ?? 'A pet owner'} '
                'has booked your available slot.\n'
                'Pet: ${_petName ?? 'Pet'}\n'
                'Visit reason: ${_reason ?? 'Appointment'}\n'
                'Date: ${fmtDateLong(widget.slotTime)}\n'
                'Time: ${widget.timeSlot}',

            'appointmentId': appointmentRef.id,
            'relatedId': appointmentRef.id,

            'petId': _petId,
            'petName': _petName,

            'veterinarianId': widget.vet.id,

            'read': false,
            'isCompleted': false,

            'createdAt': FieldValue.serverTimestamp(),
            'deliveryStatus': 'in_app',
          },
        );
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              BookingPendingScreen(
                appointmentId: appointmentRef.id,
                code: appointmentCode,
              ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      pvSnack(
        context,
        'Booking failed: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _infoRow({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: 14,
            bottom: 8,
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: pvInk,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFD5E3E4),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: pvTeal),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    color: pvInk,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId =
        FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF4FAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4FAFA),
        centerTitle: true,
        title: const Text(
          'Book Appointment',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _firestore
                .collection('pets')
                .where(
              'ownerId',
              isEqualTo: currentUserId,
            )
                .snapshots(),
            builder: (context, snapshot) {
              final pets = snapshot.data?.docs ?? [];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(
                      top: 14,
                      bottom: 8,
                    ),
                    child: Text(
                      'Select Pet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: pvInk,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      if (pets.isEmpty) {
                        pvSnack(
                          context,
                          'Add a pet profile before booking.',
                        );
                      } else {
                        _pickPet(pets);
                      }
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFD5E3E4),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.pets,
                            color: pvTeal,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _petId == null
                                  ? (snapshot.hasData
                                  ? (pets.isEmpty
                                  ? 'No pets added yet'
                                  : 'Select your pet')
                                  : 'Loading pets...')
                                  : '$_petName ($_petType)',
                              style: TextStyle(
                                fontSize: 15,
                                color: _petId == null
                                    ? Colors.black45
                                    : pvInk,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            color: Colors.black54,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          _infoRow(
            label: 'Veterinarian',
            value: widget.vet.name,
            icon: Icons.medical_services_outlined,
          ),

          _infoRow(
            label: 'Appointment Date',
            value: fmtDateLong(widget.slotTime),
            icon: Icons.calendar_today_outlined,
          ),

// Latest published slot range.
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _firestore
                .collection('vetSlots')
                .doc(widget.slotId)
                .snapshots(),
            builder: (context, snapshot) {
              final slotData = snapshot.data?.data();

              final displayedTime =
                  slotData?['timeRange']?.toString() ??
                      widget.timeSlot;

              return _infoRow(
                label: 'Appointment Time',
                value: displayedTime,
                icon: Icons.access_time,
              );
            },
          ),

          _infoRow(
            label: 'Clinic',
            value: widget.vet.clinic,
            icon: Icons.local_hospital_outlined,
          ),

          const Padding(
            padding: EdgeInsets.only(
              top: 14,
              bottom: 8,
            ),
            child: Text(
              'Visit Reason',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: pvInk,
              ),
            ),
          ),

          InkWell(
            onTap: _pickReason,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFD5E3E4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.medical_services_outlined,
                    color: pvTeal,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _reason ?? 'Select visit reason',
                      style: TextStyle(
                        fontSize: 15,
                        color: _reason == null
                            ? Colors.black45
                            : pvInk,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.black54,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 28),

          PvButton(
            label: 'Confirm Booking',
            color: pvTeal,
            busy: _saving,
            onPressed: _saving ? null : _confirm,
          ),
        ],
      ),
    );
  }
}
