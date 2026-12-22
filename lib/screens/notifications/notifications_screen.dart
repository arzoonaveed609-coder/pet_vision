
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pet_vision/providers/remainder_provider.dart';
import 'package:pet_vision/screens/remainders/reminders_screen.dart';

const _purple = Color(0xFF7044D5);

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
  GlobalKey<ScaffoldMessengerState>();

  String _filter = 'All';
  bool _creating = false;

  String get _uid =>
      FirebaseAuth.instance.currentUser?.uid ?? '';

  CollectionReference<Map<String, dynamic>> get _items =>
      FirebaseFirestore.instance.collection('notifications');

  void _showMessage(String message) {
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  String _filterType(String filter) {
    switch (filter) {
      case 'Reminders':
        return 'Reminder';
      case 'Alerts':
        return 'Alert';
      case 'Updates':
        return 'Update';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Notifications'),
          actions: [
            IconButton(
              tooltip: 'Pet care reminders',
              icon: const Icon(Icons.event_note),
              onPressed: () {
                if (_uid.isEmpty) return;

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        RemindersScreen(ownerId: _uid),
                  ),
                );
              },
            ),
            IconButton(
              tooltip: 'Create notification',
              icon: const Icon(Icons.add_alert_outlined),
              onPressed: _creating ? null : _create,
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _creating ? null : _create,
          backgroundColor: _purple,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text(
            'Create',
            style: TextStyle(color: Colors.white),
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', 'Reminders', 'Alerts', 'Updates']
                      .map(
                        (filter) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: _filter == filter,
                        onSelected: (selected) {
                          if (!selected || !mounted) return;

                          setState(() {
                            _filter = filter;
                          });
                        },
                      ),
                    ),
                  )
                      .toList(),
                ),
              ),
            ),
            Expanded(
              child: _uid.isEmpty
                  ? const Center(
                child: Text(
                  'Please sign in to view notifications.',
                ),
              )
                  : StreamBuilder<
                  QuerySnapshot<Map<String, dynamic>>>(
                stream: _items
                    .where('ownerId', isEqualTo: _uid)
                    .snapshots(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'Could not load notifications:\n${snap.error}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  if (snap.connectionState ==
                      ConnectionState.waiting &&
                      !snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (!snap.hasData) {
                    return const Center(
                      child: Text(
                        'No notifications available.',
                      ),
                    );
                  }

                  final requiredType = _filterType(_filter);

                  final docs = snap.data!.docs.where((doc) {
                    final type =
                        '${doc.data()['type'] ?? 'Reminder'}';

                    return _filter == 'All' ||
                        type == requiredType;
                  }).toList()
                    ..sort(
                          (a, b) => _date(b.data()).compareTo(
                        _date(a.data()),
                      ),
                    );

                  if (docs.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'No notifications yet. '
                              'Create a reminder or alert.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data();

                      final type =
                          '${data['type'] ?? 'Reminder'}';
                      final isRead = data['read'] == true;

                      return Card(
                        margin: const EdgeInsets.only(
                          bottom: 12,
                        ),
                        child: ListTile(
                          contentPadding:
                          const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor:
                            const Color(0xFFF0EAFE),
                            child: Icon(
                              type == 'Alert'
                                  ? Icons.info_outline
                                  : type == 'Update'
                                  ? Icons.system_update_alt
                                  : Icons
                                  .notifications_active_outlined,
                              color: _purple,
                            ),
                          ),
                          title: Text(
                            '${data['title'] ?? 'Notification'}',
                            style: TextStyle(
                              fontWeight: isRead
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(
                              top: 5,
                            ),
                            child: Text(
                              '${data['message'] ?? ''}\n'
                                  '${_date(data).toLocal()}',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          isThreeLine: true,
                          trailing: Icon(
                            isRead
                                ? Icons.check_circle_outline
                                : Icons.circle,
                            color: isRead ? Colors.grey : _purple,
                            size: isRead ? 20 : 10,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    NotificationDetailScreen(
                                      id: doc.id,
                                      data: data,
                                    ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static DateTime _date(Map<String, dynamic> data) {
    final value = data['scheduledAt'] ?? data['createdAt'];

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  Future<void> _create() async {
    if (_uid.isEmpty || _creating) return;

    setState(() {
      _creating = true;
    });

    final titleController = TextEditingController();
    final messageController = TextEditingController();

    try {
      final pets = await FirebaseFirestore.instance
          .collection('pets')
          .where('ownerId', isEqualTo: _uid)
          .get();

      if (!mounted) return;

      if (pets.docs.isEmpty) {
        _showMessage('Add a pet before creating a notification.');
        return;
      }

      String type = 'Reminder';
      String petId = pets.docs.first.id;

      DateTime date = DateTime.now().add(
        const Duration(days: 1),
      );

      TimeOfDay time = const TimeOfDay(
        hour: 9,
        minute: 0,
      );

      final saved = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (sheetContext, updateSheet) {
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  MediaQuery.of(sheetContext).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Create Notification',
                        style: Theme.of(sheetContext)
                            .textTheme
                            .titleLarge,
                      ),
                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        value: type,
                        decoration: const InputDecoration(
                          labelText: 'Notification type',
                          border: OutlineInputBorder(),
                        ),
                        items: ['Reminder', 'Alert', 'Update']
                            .map(
                              (item) => DropdownMenuItem<String>(
                            value: item,
                            child: Text(item),
                          ),
                        )
                            .toList(),
                        onChanged: (value) {
                          if (value == null ||
                              !sheetContext.mounted) {
                            return;
                          }

                          updateSheet(() {
                            type = value;
                          });
                        },
                      ),

                      const SizedBox(height: 12),

                      TextField(
                        controller: titleController,
                        textCapitalization:
                        TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Title',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 12),

                      TextField(
                        controller: messageController,
                        maxLength: 200,
                        maxLines: 3,
                        textCapitalization:
                        TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Message',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 12),

                      DropdownButtonFormField<String>(
                        value: petId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Select pet',
                          border: OutlineInputBorder(),
                        ),
                        items: pets.docs.map((pet) {
                          final petData = pet.data();

                          return DropdownMenuItem<String>(
                            value: pet.id,
                            child: Text(
                              '${petData['name'] ?? 'Pet'} '
                                  "(${petData['type'] ?? ''})",
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null ||
                              !sheetContext.mounted) {
                            return;
                          }

                          updateSheet(() {
                            petId = value;
                          });
                        },
                      ),

                      const SizedBox(height: 8),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.calendar_month,
                          color: _purple,
                        ),
                        title: const Text('Select date'),
                        subtitle: Text(
                          '${date.year}-'
                              '${date.month.toString().padLeft(2, '0')}-'
                              '${date.day.toString().padLeft(2, '0')}',
                        ),
                        trailing: const Icon(Icons.edit_calendar),
                        onTap: () async {
                          final selectedDate = await showDatePicker(
                            context: sheetContext,
                            initialDate: date,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365 * 3),
                            ),
                          );

                          if (!sheetContext.mounted) return;

                          if (selectedDate != null) {
                            updateSheet(() {
                              date = DateTime(
                                selectedDate.year,
                                selectedDate.month,
                                selectedDate.day,
                              );
                            });
                          }
                        },
                      ),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.access_time,
                          color: _purple,
                        ),
                        title: const Text('Select time'),
                        subtitle: Text(time.format(sheetContext)),
                        trailing: const Icon(Icons.schedule),
                        onTap: () async {
                          final selectedTime = await showTimePicker(
                            context: sheetContext,
                            initialTime: time,
                          );

                          if (!sheetContext.mounted) return;

                          if (selectedTime != null) {
                            updateSheet(() {
                              time = selectedTime;
                            });
                          }
                        },
                      ),

                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext, true);
                          },
                          icon: const Icon(Icons.save),
                          label: const Text('Save Notification'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );

      if (!mounted || saved != true) return;

      final title = titleController.text.trim();
      final message = messageController.text.trim();

      if (title.isEmpty || message.isEmpty) {
        _showMessage('Title and message are required.');
        return;
      }

      final scheduled = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );

      if (!scheduled.isAfter(DateTime.now())) {
        _showMessage('Please choose a future date and time.');
        return;
      }

      final selectedPet = pets.docs.firstWhere(
            (pet) => pet.id == petId,
      );

      final petName =
          '${selectedPet.data()['name'] ?? 'Pet'}';

      if (type == 'Reminder') {
        await context.read<ReminderProvider>().addReminder(
          ownerId: _uid,
          petId: petId,
          petName: petName,
          title: title,
          category: 'General',
          dueAt: scheduled,
          notes: message,
        );
      } else {
        await _items.add({
          'ownerId': _uid,
          'petId': petId,
          'petName': petName,
          'type': type,
          'title': title,
          'message': message,
          'category': type,
          'scheduledAt': Timestamp.fromDate(scheduled),
          'createdAt': FieldValue.serverTimestamp(),
          'read': false,
          'isCompleted': false,
          'deliveryStatus': 'in_app_scheduled',
        });
      }

      if (!mounted) return;

      _showMessage('Notification saved successfully.');
    } catch (e) {
      if (mounted) {
        _showMessage('Could not save notification: $e');
      }
    } finally {
      titleController.dispose();
      messageController.dispose();

      if (mounted) {
        setState(() {
          _creating = false;
        });
      }
    }
  }
}

class NotificationDetailScreen extends StatefulWidget {
  final String id;
  final Map<String, dynamic> data;

  const NotificationDetailScreen({
    super.key,
    required this.id,
    required this.data,
  });

  @override
  State<NotificationDetailScreen> createState() =>
      _NotificationDetailScreenState();
}

class _NotificationDetailScreenState
    extends State<NotificationDetailScreen> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
  GlobalKey<ScaffoldMessengerState>();

  bool _deleting = false;

  void _showMessage(String message) {
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  @override
  void initState() {
    super.initState();
    _markAsRead();
  }

  Future<void> _markAsRead() async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(widget.id)
          .update({
        'read': true,
      });
    } catch (e) {
      debugPrint('Notification read update failed: $e');
    }
  }

  Future<void> _deleteNotification() async {
    if (_deleting) return;

    setState(() {
      _deleting = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(widget.id)
          .delete();

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _deleting = false;
      });

      _showMessage('Could not delete notification: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;

    final when = data['scheduledAt'] is Timestamp
        ? (data['scheduledAt'] as Timestamp).toDate()
        : null;

    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Notification Details'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 24),

              const CircleAvatar(
                radius: 42,
                backgroundColor: Color(0xFFF0EAFE),
                child: Icon(
                  Icons.notifications_active,
                  color: _purple,
                  size: 42,
                ),
              ),

              const SizedBox(height: 22),

              Text(
                '${data['title'] ?? 'Notification'}',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 8),

              Text(
                '${data['type'] ?? 'Reminder'}',
                style: const TextStyle(
                  color: _purple,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 20),

              Text(
                '${data['message'] ?? ''}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 20),

              if (data['petName'] != null)
                ListTile(
                  leading: const Icon(
                    Icons.pets,
                    color: _purple,
                  ),
                  title: Text('${data['petName']}'),
                ),

              if (when != null)
                ListTile(
                  leading: const Icon(
                    Icons.calendar_month,
                    color: _purple,
                  ),
                  title: Text(when.toLocal().toString()),
                ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed:
                  _deleting ? null : _deleteNotification,
                  icon: _deleting
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.delete_outline),
                  label: Text(
                    _deleting
                        ? 'Deleting...'
                        : 'Delete notification',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
