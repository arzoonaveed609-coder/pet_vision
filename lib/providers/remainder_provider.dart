import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:pet_vision/services/local_reminder_notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:pet_vision/services/local_reminder_notification_service.dart';

class ReminderProvider extends ChangeNotifier {
  ReminderProvider({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  bool _busy = false;
  String? _error;

  bool get isBusy => _busy;
  String? get error => _error;

  CollectionReference<Map<String, dynamic>> get _reminders =>
      _db.collection('notifications');

  Stream<QuerySnapshot<Map<String, dynamic>>> watchReminders(
      String ownerId,
      ) {
    return _reminders
        .where('ownerId', isEqualTo: ownerId)
        .snapshots();
  }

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

  Future<void> deleteReminder(String id) async {
    await LocalReminderNotificationService.cancel(id);
    await _reminders.doc(id).delete();
  }

  Future<List<PendingNotificationRequest>>
  getPendingReminders() {
    return LocalReminderNotificationService.getPendingReminders();
  }
}
