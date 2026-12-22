import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/providers/remainder_provider.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class RemindersScreen extends StatelessWidget {
  final String ownerId;

  const RemindersScreen({
    super.key,
    required this.ownerId,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ReminderProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pet Reminders'),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: pvPurple,
        foregroundColor: Colors.white,
        onPressed: () => _addReminder(context, provider),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: provider.watchReminders(ownerId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Could not load reminders: ${snapshot.error}'),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: pvPurple),
            );
          }

          // Sirf Reminder type wali notifications show hongi.
          final docs = (snapshot.data?.docs ?? []).where((doc) {
            return (doc.data()['type'] ?? 'Reminder') == 'Reminder';
          }).toList()
            ..sort((a, b) {
              final aDate = a.data()['scheduledAt'];
              final bDate = b.data()['scheduledAt'];

              final aTime = aDate is Timestamp
                  ? aDate.toDate()
                  : DateTime(1970);

              final bTime = bDate is Timestamp
                  ? bDate.toDate()
                  : DateTime(1970);

              return aTime.compareTo(bTime);
            });

          if (docs.isEmpty) {
            return const Center(
              child: Text('No reminders added yet.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();

              final completed = data['isCompleted'] == true;
              final scheduledAt = data['scheduledAt'];

              final dueAt = scheduledAt is Timestamp
                  ? scheduledAt.toDate()
                  : null;

              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: CheckboxListTile(
                  value: completed,
                  activeColor: pvPurple,
                  onChanged: (value) async {
                    try {
                      await provider.setCompleted(
                        doc.id,
                        value ?? false,
                      );
                    } catch (e) {
                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Could not update reminder: $e'),
                        ),
                      );
                    }
                  },
                  title: Text(
                    data['title'] ?? 'Reminder',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: completed
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  subtitle: Text(
                    '${data['category'] ?? 'General'}\n'
                        '${dueAt == null ? 'No date selected' : dueAt.toLocal().toString().split('.').first}',
                  ),
                  isThreeLine: true,
                  secondary: IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    onPressed: () async {
                      try {
                        await provider.deleteReminder(doc.id);
                      } catch (e) {
                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Could not delete reminder: $e'),
                          ),
                        );
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _addReminder(
      BuildContext context,
      ReminderProvider provider,
      ) async {
    final controller = TextEditingController();

    DateTime selectedDate = DateTime.now().add(
      const Duration(days: 1),
    );

    TimeOfDay selectedTime = const TimeOfDay(
      hour: 9,
      minute: 0,
    );

    String category = 'General';

    try {
      await showDialog(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, updateDialog) {
              return AlertDialog(
                title: const Text('Add Pet Reminder'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: controller,
                        decoration: const InputDecoration(
                          labelText: 'Reminder Title',
                          hintText: 'e.g. Vaccination',
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: category,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        items: [
                          'General',
                          'Vaccination',
                          'Medication',
                          'Grooming',
                          'Checkup',
                        ].map((item) {
                          return DropdownMenuItem(
                            value: item,
                            child: Text(item),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            updateDialog(() {
                              category = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_month),
                        title: const Text('Select date'),
                        subtitle: Text(
                          '${selectedDate.year}-'
                              '${selectedDate.month.toString().padLeft(2, '0')}-'
                              '${selectedDate.day.toString().padLeft(2, '0')}',
                        ),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: selectedDate,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365 * 3),
                            ),
                          );

                          if (picked != null) {
                            updateDialog(() {
                              selectedDate = DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                              );
                            });
                          }
                        },
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.access_time),
                        title: const Text('Select time'),
                        subtitle: Text(
                          selectedTime.format(dialogContext),
                        ),
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: dialogContext,
                            initialTime: selectedTime,
                          );

                          if (picked != null) {
                            updateDialog(() {
                              selectedTime = picked;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      final title = controller.text.trim();

                      if (title.isEmpty) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter reminder title.'),
                          ),
                        );
                        return;
                      }

                      final dueAt = DateTime(
                        selectedDate.year,
                        selectedDate.month,
                        selectedDate.day,
                        selectedTime.hour,
                        selectedTime.minute,
                      );

                      if (!dueAt.isAfter(DateTime.now())) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Please select a future date and time.',
                            ),
                          ),
                        );
                        return;
                      }

                      try {
                        await provider.addReminder(
                          ownerId: ownerId,
                          petId: '',
                          title: title,
                          category: category,
                          dueAt: dueAt,
                        );

                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                      } catch (e) {
                        if (!dialogContext.mounted) return;

                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    },
                    child: const Text('Save'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }
}