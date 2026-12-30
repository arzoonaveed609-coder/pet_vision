
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:pet_vision/services/local_reminder_notification_service.dart';

class ReminderProvider extends ChangeNotifier {
  ReminderProvider({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  bool _busy = false;
  String? _error;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _consultationSubscription;

  String? _activeUserId;
  String? _activeRole;

  bool get isBusy => _busy;
  String? get error => _error;

  CollectionReference<Map<String, dynamic>> get _reminders =>
      _db.collection('notifications');

  // =====================================================
  // WATCH PET OWNER NOTIFICATIONS
  // =====================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> watchReminders(
      String userId,
      ) {
    return _reminders
        .where(
      Filter.or(
        Filter('ownerId', isEqualTo: userId),
        Filter('recipientId', isEqualTo: userId),
      ),
    )
        .snapshots();
  }

  // =====================================================
  // CONSULTATION START NOTIFICATIONS
  // PET OWNER + VETERINARIAN
  // =====================================================

  Future<void> startConsultationNotifications({
    required String userId,
    required String role,
  }) async {
    if (userId.trim().isEmpty) return;

    final normalizedRole = role.trim().toLowerCase();

    if (normalizedRole != 'pet_owner' &&
        normalizedRole != 'veterinarian') {
      debugPrint(
        'Consultation notifications: unsupported role $normalizedRole',
      );
      return;
    }

    if (_activeUserId == userId &&
        _activeRole == normalizedRole &&
        _consultationSubscription != null) {
      return;
    }

    await stopConsultationNotifications();

    _activeUserId = userId;
    _activeRole = normalizedRole;

    final appointmentField = normalizedRole == 'pet_owner'
        ? 'ownerId'
        : 'veterinarianId';

    debugPrint(
      'Starting consultation monitoring: '
          '$normalizedRole ($userId)',
    );

    _consultationSubscription = _db
        .collection('appointments')
        .where(appointmentField, isEqualTo: userId)
        .snapshots()
        .listen(
          (snapshot) async {
        for (final doc in snapshot.docs) {
          try {
            // Ignore old events if another user has logged in.
            if (_activeUserId != userId ||
                _activeRole != normalizedRole) {
              return;
            }

            await _processConsultationAppointment(
              appointmentId: doc.id,
              data: doc.data(),
              role: normalizedRole,
            );
          } catch (e, st) {
            debugPrint(
              'Consultation notification error '
                  'for ${doc.id}: $e',
            );
            debugPrintStack(stackTrace: st);
          }
        }
      },
      onError: (error) {
        debugPrint(
          'Consultation appointment stream error: $error',
        );
      },
    );
  }

  // =====================================================
  // PROCESS ONE APPOINTMENT
  // =====================================================

  Future<void> _processConsultationAppointment({
    required String appointmentId,
    required Map<String, dynamic> data,
    required String role,
  }) async {
    final notificationId =
        'consultation_started_$appointmentId';

    final status = '${data['status'] ?? ''}'
        .trim()
        .toLowerCase();

    // Only accepted appointments are eligible.
    if (status != 'accepted') {
      await LocalReminderNotificationService.cancel(
        notificationId,
      );

      debugPrint(
        'Consultation notification cancelled: '
            '$appointmentId ($status)',
      );
      return;
    }

    // Read appointment date.
    final rawDate = data['appointmentDate'];

    DateTime? appointmentDate;

    if (rawDate is Timestamp) {
      appointmentDate = rawDate.toDate();
    } else if (rawDate is DateTime) {
      appointmentDate = rawDate;
    }

    if (appointmentDate == null) {
      debugPrint(
        'Appointment $appointmentId: appointmentDate missing.',
      );
      return;
    }

    // Read appointment time slot.
    final timeSlot =
    '${data['timeSlot'] ?? data['timeRange'] ?? ''}'.trim();

    if (timeSlot.isEmpty) {
      debugPrint(
        'Appointment $appointmentId: timeSlot missing.',
      );
      return;
    }

    // Extract starting time.
    final match = RegExp(
      r'(\d{1,2}):(\d{2})\s*(AM|PM)?',
      caseSensitive: false,
    ).firstMatch(timeSlot);

    if (match == null) {
      debugPrint(
        'Appointment $appointmentId: invalid timeSlot $timeSlot',
      );
      return;
    }

    int hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)?.toUpperCase();

    if (period == 'PM' && hour < 12) {
      hour += 12;
    } else if (period == 'AM' && hour == 12) {
      hour = 0;
    }

    if (hour > 23 || minute > 59) {
      debugPrint(
        'Appointment $appointmentId: invalid hour/minute.',
      );
      return;
    }

    final consultationStart = DateTime(
      appointmentDate.year,
      appointmentDate.month,
      appointmentDate.day,
      hour,
      minute,
    );

    // If appointment time has passed, remove any old pending alert.
    if (!consultationStart.isAfter(DateTime.now())) {
      await LocalReminderNotificationService.cancel(
        notificationId,
      );

      debugPrint(
        'Consultation already started or passed: $appointmentId',
      );
      return;
    }

    // Schedule on the current logged-in user's device.
    await LocalReminderNotificationService.schedule(
      documentId: notificationId,
      title: 'Consultation Time Started',
      body:
      'Your scheduled consultation with the veterinarian has started. You can now connect.',
      dueAt: consultationStart,
    );

    debugPrint(
      'Consultation notification scheduled successfully: '
          '$appointmentId | $role | $consultationStart',
    );
  }

  // =====================================================
  // STOP CONSULTATION MONITORING
  // =====================================================

  Future<void> stopConsultationNotifications() async {
    await _consultationSubscription?.cancel();

    _consultationSubscription = null;
    _activeUserId = null;
    _activeRole = null;

    debugPrint('Consultation notification monitoring stopped.');
  }

  // =====================================================
  // NORMAL PET REMINDERS
  // =====================================================

  Future<void> addReminder({
    required String ownerId,
    required String petId,
    required String title,
    required String category,
    required DateTime dueAt,
    String notes = '',
    String petName = '',
  }) async {
    if (title.trim().isEmpty) {
      throw Exception('Reminder title is required.');
    }

    if (!dueAt.isAfter(DateTime.now())) {
      throw Exception(
        'Please select a future reminder date and time.',
      );
    }

    _busy = true;
    _error = null;
    notifyListeners();

    try {
      final reminderRef = _reminders.doc();

      await reminderRef.set({
        'ownerId': ownerId,
        'petId': petId,
        'petName': petName,
        'type': 'Reminder',
        'title': title.trim(),
        'message': notes.trim(),
        'category': category,
        'scheduledAt': Timestamp.fromDate(dueAt),
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
        'isCompleted': false,
        'deliveryStatus': 'saving',
      });

      try {
        await LocalReminderNotificationService.schedule(
          documentId: reminderRef.id,
          title: title.trim(),
          body: notes.trim().isEmpty
              ? category
              : '$category • ${notes.trim()}',
          dueAt: dueAt,
        );

        await reminderRef.update({
          'deliveryStatus': 'device_scheduled',
          'notificationError': FieldValue.delete(),
        });
      } catch (notificationError) {
        await reminderRef.update({
          'deliveryStatus': 'schedule_failed',
          'notificationError': notificationError.toString(),
        });

        throw Exception(
          'Reminder saved, but Android notification could not '
              'be scheduled: $notificationError',
        );
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  // =====================================================
  // COMPLETE / RESTORE REMINDER
  // =====================================================

  Future<void> setCompleted(String id, bool value) async {
    final docRef = _reminders.doc(id);

    if (value) {
      await LocalReminderNotificationService.cancel(id);

      await docRef.update({
        'isCompleted': true,
        'deliveryStatus': 'completed',
      });

      return;
    }

    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw Exception('Reminder not found.');
    }

    final data = snapshot.data()!;
    final scheduledAt = data['scheduledAt'];

    if (scheduledAt is! Timestamp) {
      throw Exception('Reminder date is missing.');
    }

    final dueAt = scheduledAt.toDate();

    if (!dueAt.isAfter(DateTime.now())) {
      throw Exception(
        'This reminder time has already passed. '
            'Please create a new reminder.',
      );
    }

    await LocalReminderNotificationService.schedule(
      documentId: id,
      title: '${data['title'] ?? 'Pet Reminder'}',
      body: '${data['message'] ?? ''}',
      dueAt: dueAt,
    );

    await docRef.update({
      'isCompleted': false,
      'deliveryStatus': 'device_scheduled',
    });
  }

  // =====================================================
  // DELETE REMINDER
  // =====================================================

  Future<void> deleteReminder(String id) async {
    await LocalReminderNotificationService.cancel(id);

    await _reminders.doc(id).delete();
  }

  // =====================================================
  // GET PENDING NOTIFICATIONS
  // =====================================================

  Future<List<PendingNotificationRequest>> getPendingReminders() {
    return LocalReminderNotificationService.getPendingReminders();
  }

  // =====================================================
  // DISPOSE
  // =====================================================

  @override
  void dispose() {
    _consultationSubscription?.cancel();
    _consultationSubscription = null;

    super.dispose();
  }
}
