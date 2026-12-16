import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Uses a dedicated `reminders` collection; existing pet/AI collections are untouched.
class ReminderProvider extends ChangeNotifier {
  ReminderProvider({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  bool _busy = false;
  String? _error;
  bool get isBusy => _busy;
  String? get error => _error;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchReminders(String ownerId) => _db
      .collection('reminders').where('ownerId', isEqualTo: ownerId)
      .orderBy('dueAt').snapshots();

  Future<void> addReminder({required String ownerId, required String petId,
    required String title, required String category, required DateTime dueAt,
    String notes = ''}) async {
    if (title.trim().isEmpty) throw Exception('Reminder title is required.');
    _busy = true; _error = null; notifyListeners();
    try {
      await _db.collection('reminders').add({
        'ownerId': ownerId, 'petId': petId, 'title': title.trim(),
        'category': category, 'notes': notes.trim(), 'dueAt': Timestamp.fromDate(dueAt),
        'isCompleted': false, 'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) { _error = e.toString(); rethrow; }
    finally { _busy = false; notifyListeners(); }
  }
  Future<void> setCompleted(String id, bool value) =>
      _db.collection('reminders').doc(id).update({'isCompleted': value});
  Future<void> deleteReminder(String id) => _db.collection('reminders').doc(id).delete();
}
