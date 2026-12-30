
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pet_vision/providers/navigation_provider.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/consultation/consultation_screens.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

Stream<DocumentSnapshot<Map<String, dynamic>>> _watchAppt(
    String id,
    ) =>
    FirebaseFirestore.instance
        .collection('appointments')
        .doc(id)
        .snapshots();

void _backToHome(BuildContext context) {
  context.read<NavigationProvider>().select(0);
  Navigator.of(context).popUntil((r) => r.isFirst);
}

/// Returns the complete appointment time range.
/// Supports old appointments that only contain timeSlot.
String _appointmentTimeText(
    Map<String, dynamic> appointment,
    DateTime? date,
    ) {
  final timeRange = '${appointment['timeRange'] ?? ''}'.trim();

  if (timeRange.isNotEmpty) {
    return timeRange;
  }

  final startTime =
  '${appointment['timeSlot'] ?? ''}'.trim();

  final endTime =
  '${appointment['endTimeSlot'] ?? ''}'.trim();

  if (startTime.isNotEmpty && endTime.isNotEmpty) {
    return '$startTime - $endTime';
  }

  if (startTime.isNotEmpty) {
    return startTime;
  }

  return date == null ? '-' : fmtClock(date);
}

/// Opens the right screen for an appointment.
void openAppointment(
    BuildContext context,
    String id,
    String status,
    ) {
  final answered =
      status == 'accepted' || status == 'rejected';

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => answered
          ? AppointmentResponseScreen(
        appointmentId: id,
      )
          : AppointmentDetailsScreen(
        appointmentId: id,
      ),
    ),
  );
}

// ======================================================
// SCREEN 6: BOOKING PENDING
// ======================================================

class BookingPendingScreen extends StatelessWidget {
  final String appointmentId;
  final String code;

  const BookingPendingScreen({
    super.key,
    required this.appointmentId,
    required this.code,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4FAFA),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            24,
            0,
            24,
            24,
          ),
          child: Column(
            children: [
              const Spacer(),
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  const Icon(
                    Icons.calendar_month,
                    size: 150,
                    color: pvTeal,
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.access_time_filled,
                      size: 56,
                      color: pvTeal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Booking Pending',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: pvInk,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your appointment request has been sent to the veterinarian.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: pvTealSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    const Text('Appointment ID'),
                    const SizedBox(height: 4),
                    Text(
                      code,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: pvInk,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              PvButton(
                label: 'View Appointment Details',
                color: pvTeal,
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          AppointmentDetailsScreen(
                            appointmentId: appointmentId,
                          ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================
// SCREEN 7: APPOINTMENT RESPONSE
// ======================================================

class AppointmentResponseScreen extends StatelessWidget {
  final String appointmentId;

  const AppointmentResponseScreen({
    super.key,
    required this.appointmentId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4FAFA),
        centerTitle: true,
        title: const Text(
          'Appointment Response',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: StreamBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
        stream: _watchAppt(appointmentId),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Text(
                'Could not load appointment: ${snap.error}',
              ),
            );
          }

          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: pvTeal,
              ),
            );
          }

          final a = snap.data!.data();

          if (a == null) {
            return const Center(
              child: Text('Appointment not found.'),
            );
          }

          final status = '${a['status'] ?? 'pending'}';

          final accepted =
              status == 'accepted' ||
                  status == 'completed';

          final rejected = status == 'rejected';

          final date = tsToDate(a['appointmentDate']);

          final timeText = _appointmentTimeText(
            a,
            date,
          );

          final color = accepted
              ? pvGreen
              : (rejected ? pvRed : pvOrange);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              20,
              4,
              20,
              24,
            ),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        VetAvatar(
                          url: '${a['vetPhotoUrl'] ?? ''}',
                          radius: 32,
                          verified: true,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${a['veterinarianName'] ?? 'Veterinarian'}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${a['clinicName'] ?? 'Veterinary Clinic'}',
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
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5EEFB),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            accepted
                                ? Icons.check
                                : (rejected
                                ? Icons.close
                                : Icons.hourglass_top),
                            color: color,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              accepted
                                  ? 'Your appointment request has been accepted.'
                                  : rejected
                                  ? 'Your appointment request has been rejected.'
                                  : 'Your appointment request is pending.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              Center(
                child: PvSuccessCircle(
                  color: color,
                  size: 86,
                  icon: accepted
                      ? Icons.check
                      : (rejected
                      ? Icons.close
                      : Icons.hourglass_top),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: Text(
                  accepted
                      ? 'Appointment Accepted!'
                      : (rejected
                      ? 'Appointment Rejected'
                      : 'Appointment Pending'),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: pvInk,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  accepted
                      ? 'Your appointment is confirmed.'
                      : rejected
                      ? 'Please choose another time or veterinarian.'
                      : 'Waiting for the veterinarian to respond.',
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: pvTealSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          color: pvTeal,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Date: ${date == null ? '-' : fmtDateLong(date)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.access_time,
                          color: pvTeal,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Time: $timeText',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              PvButton(
                label: 'View Details',
                color: pvTeal,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          AppointmentDetailsScreen(
                            appointmentId: appointmentId,
                          ),
                    ),
                  );
                },
              ),

              // Pet Owner: consultation chat.
              // History remains accessible after slot expiry.
              if (accepted) ...[
                const SizedBox(height: 12),
                PvButton(
                  label: status == 'completed'
                      ? 'View Consultation Chat'
                      : 'Open Consultation Chat',
                  color: pvTeal,
                  onPressed: () {
                    openConsultationChat(
                      context,
                      appointmentId,
                    );
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

// ======================================================
// SCREEN 8: APPOINTMENT DETAILS
// ======================================================

class AppointmentDetailsScreen extends StatelessWidget {
  final String appointmentId;

  const AppointmentDetailsScreen({
    super.key,
    required this.appointmentId,
  });

  Widget _detail(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(
            icon,
            color: pvTeal,
            size: 30,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 13,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: pvInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4FAFA),
        centerTitle: true,
        title: const Text(
          'Appointment Details',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: StreamBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
        stream: _watchAppt(appointmentId),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Text(
                'Could not load appointment: ${snap.error}',
              ),
            );
          }

          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: pvTeal,
              ),
            );
          }

          final a = snap.data!.data();

          if (a == null) {
            return const Center(
              child: Text('Appointment not found.'),
            );
          }

          final status = '${a['status'] ?? 'pending'}';

          final color = statusColor(status);

          final date = tsToDate(a['appointmentDate']);

          final timeText = _appointmentTimeText(
            a,
            date,
          );

          final msg = {
            'accepted':
            'Your appointment has been successfully confirmed.',
            'completed':
            'Your consultation has been completed.',
            'rejected':
            'The veterinarian could not accept this appointment.',
          }[status] ??
              'Waiting for the veterinarian to respond.';

          // Prescription tabhi show hogi jab vet record save kar chuka ho.
          final medicalRecordId =
          '${a['medicalRecordId'] ?? ''}'.trim();

          final hasPrescription =
              status == 'completed' &&
                  medicalRecordId.isNotEmpty;

          // Accepted aur completed appointments ki chat
          // history dono cases mein accessible rahegi.
          final canOpenChat =
              status == 'accepted' ||
                  status == 'completed';

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              20,
              8,
              20,
              24,
            ),
            children: [
              Center(
                child: PvSuccessCircle(
                  color: color,
                  size: 84,
                  icon: status == 'rejected'
                      ? Icons.close
                      : (status == 'pending'
                      ? Icons.hourglass_top
                      : Icons.check),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  statusLabel(status),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  msg,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFDCEBEC),
                  ),
                ),
                child: Column(
                  children: [
                    _detail(
                      Icons.pets,
                      'Pet',
                      '${a['petName'] ?? 'Pet'} (${a['petType'] ?? 'Pet'})',
                    ),
                    const Divider(height: 1),
                    _detail(
                      Icons.calendar_today_outlined,
                      'Date',
                      date == null
                          ? '-'
                          : fmtDateLong(date),
                    ),
                    const Divider(height: 1),
                    _detail(
                      Icons.access_time,
                      'Appointment Time',
                      timeText,
                    ),
                    const Divider(height: 1),
                    _detail(
                      Icons.medical_services_outlined,
                      'Reason',
                      '${a['reason'] ?? 'Consultation'}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Pet Owner: consultation chat.
              // Expired appointments can still open history.
              if (canOpenChat) ...[
                PvButton(
                  label: status == 'completed'
                      ? 'View Consultation Chat'
                      : 'Open Consultation Chat',
                  color: pvTeal,
                  onPressed: () {
                    openConsultationChat(
                      context,
                      appointmentId,
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],

              // Pet Owner: view prescription (read only).
              if (hasPrescription) ...[
                PvButton(
                  label: 'View Prescription',
                  color: pvTeal,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PrescriptionScreen(
                          appointmentId: appointmentId,
                          editable: false,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],

              PvButton(
                label: 'Back to Home',
                color: pvTeal,
                onPressed: () => _backToHome(context),
              ),
            ],
          );
        },
      ),
    );
  }
}
