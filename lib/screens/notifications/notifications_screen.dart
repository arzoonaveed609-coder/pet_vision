
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/screens/remainders/reminders_screen.dart';

const _purple = Color(0xFF7044D5);

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _filter = 'All';

  String get _uid =>
      FirebaseAuth.instance.currentUser?.uid ?? '';

  CollectionReference<Map<String, dynamic>> get _items =>
      FirebaseFirestore.instance.collection('notifications');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Pet care reminders',
            icon: const Icon(Icons.event_note),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RemindersScreen(ownerId: _uid),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Create notification',
            icon: const Icon(Icons.add_alert_outlined),
            onPressed: _create,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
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
                      (f) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: _filter == f,
                      onSelected: (_) {
                        setState(() => _filter = f);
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
                : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _items
                  .where('ownerId', isEqualTo: _uid)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Text(
                      'Could not load notifications: ${snap.error}',
                    ),
                  );
                }

                if (!snap.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final docs = snap.data!.docs.where((d) {
                  final type =
                      d.data()['type'] ?? 'Reminder';

                  return _filter == 'All' ||
                      type == _filter.substring(
                        0,
                        _filter.length -
                            (_filter.endsWith('s') ? 1 : 0),
                      );
                }).toList()
                  ..sort(
                        (a, b) => _date(b.data()).compareTo(
                      _date(a.data()),
                    ),
                  );

                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No notifications yet. Create a reminder or alert.',
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final d = docs[i];
                    final data = d.data();
                    final type =
                        '${data['type'] ?? 'Reminder'}';

                    return Card(
                      child: ListTile(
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
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${data['message'] ?? ''}\n'
                              '${_date(data).toLocal()}',
                        ),
                        isThreeLine: true,
                        trailing:
                        const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  NotificationDetailScreen(
                                    id: d.id,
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
    );
  }

  static DateTime _date(Map<String, dynamic> data) {
    final v = data['scheduledAt'] ?? data['createdAt'];

    return v is Timestamp
        ? v.toDate()
        : DateTime.fromMillisecondsSinceEpoch(0);
  }

  Future<void> _create() async {
    if (_uid.isEmpty) return;

    final pets = await FirebaseFirestore.instance
        .collection('pets')
        .where('ownerId', isEqualTo: _uid)
        .get();

    if (!mounted) return;

    if (pets.docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Add a pet before creating a pet reminder.',
          ),
        ),
      );
      return;
    }

    final title = TextEditingController();
    final message = TextEditingController();

    String type = 'Reminder';
    String petId = pets.docs.first.id;

    DateTime date = DateTime.now().add(
      const Duration(days: 1),
    );

    TimeOfDay time = const TimeOfDay(hour: 9, minute: 0);

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, set) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create Notification',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      value: type,
                      decoration: const InputDecoration(
                        labelText: 'Notification type',
                      ),
                      items: ['Reminder', 'Alert', 'Update']
                          .map(
                            (e) => DropdownMenuItem(
                          value: e,
                          child: Text(e),
                        ),
                      )
                          .toList(),
                      onChanged: (v) {
                        set(() => type = v ?? type);
                      },
                    ),

                    const SizedBox(height: 10),

                    TextField(
                      controller: title,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                      ),
                    ),

                    const SizedBox(height: 10),

                    TextField(
                      controller: message,
                      maxLength: 200,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Message',
                      ),
                    ),

                    const SizedBox(height: 10),

                    DropdownButtonFormField<String>(
                      value: petId,
                      decoration: const InputDecoration(
                        labelText: 'Select pet',
                      ),
                      items: pets.docs.map((p) {
                        return DropdownMenuItem(
                          value: p.id,
                          child: Text(
                            '${p.data()['name'] ?? 'Pet'} '
                                "(${p.data()['type'] ?? ''})",
                          ),
                        );
                      }).toList(),
                      onChanged: (v) {
                        set(() => petId = v ?? petId);
                      },
                    ),

                    const SizedBox(height: 10),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.calendar_month,
                        color: _purple,
                      ),
                      title: Text(
                        '${date.year}-'
                            '${date.month.toString().padLeft(2, '0')}-'
                            '${date.day.toString().padLeft(2, '0')}',
                      ),
                      trailing: const Icon(Icons.edit_calendar),
                      onTap: () async {
                        final d = await showDatePicker(
                          context: ctx,
                          initialDate: date,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365 * 3),
                          ),
                        );

                        if (d != null) {
                          set(() => date = d);
                        }
                      },
                    ),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.access_time,
                        color: _purple,
                      ),
                      title: Text(time.format(ctx)),
                      trailing: const Icon(Icons.schedule),
                      onTap: () async {
                        final t = await showTimePicker(
                          context: ctx,
                          initialTime: time,
                        );

                        if (t != null) {
                          set(() => time = t);
                        }
                      },
                    ),

                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx, true);
                        },
                        icon: const Icon(Icons.send),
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

    if (saved != true) {
      title.dispose();
      message.dispose();
      return;
    }

    if (title.text.trim().isEmpty ||
        message.text.trim().isEmpty) {
      title.dispose();
      message.dispose();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Title and message are required.'),
          ),
        );
      }
      return;
    }

    final scheduled = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    if (scheduled.isBefore(DateTime.now())) {
      title.dispose();
      message.dispose();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please choose a future date and time.',
            ),
          ),
        );
      }
      return;
    }

    try {
      final selectedPet = pets.docs.firstWhere(
            (p) => p.id == petId,
      );

      await _items.add({
        'ownerId': _uid,
        'petId': petId,
        'petName': selectedPet.data()['name'] ?? 'Pet',
        'type': type,
        'title': title.text.trim(),
        'message': message.text.trim(),
        'scheduledAt': Timestamp.fromDate(scheduled),
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
        'deliveryStatus': 'in_app_scheduled',
      });

      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Notification Saved'),
            content: const Text(
              'Your notification has been saved in PetVision. '
                  'Device push delivery requires Firebase Cloud '
                  'Messaging setup.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not save notification: $e',
            ),
          ),
        );
      }
    }

    title.dispose();
    message.dispose();
  }
}

class NotificationDetailScreen extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;

  const NotificationDetailScreen({
    super.key,
    required this.id,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    FirebaseFirestore.instance
        .collection('notifications')
        .doc(id)
        .update({'read': true})
        .catchError((_) {});

    final when = data['scheduledAt'] is Timestamp
        ? (data['scheduledAt'] as Timestamp).toDate()
        : null;

    return Scaffold(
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
                onPressed: () async {
                  await FirebaseFirestore.instance
                      .collection('notifications')
                      .doc(id)
                      .delete();

                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete notification'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
