
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/providers/remainder_provider.dart';
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
      body: StreamBuilder(
        stream: provider.watchReminders(ownerId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: pvPurple),
            );
          }

          final docs = snapshot.data?.docs ?? [];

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
              final dueAt = data['dueAt'];

              return Card(
                color: Colors.white,
                child: CheckboxListTile(
                  value: completed,
                  activeColor: pvPurple,
                  onChanged: (value) {
                    provider.setCompleted(
                      doc.id,
                      value ?? false,
                    );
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
                    '${data['category'] ?? 'General'} • '
                        '${dueAt == null ? 'No date' : dueAt.toDate().toString().split('.').first}',
                  ),
                  secondary: IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    onPressed: () {
                      provider.deleteReminder(doc.id);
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

  void _addReminder(
      BuildContext context,
      ReminderProvider provider,
      ) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Pet Reminder'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Reminder Title',
            hintText: 'e.g. Vaccination',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;

              try {
                await provider.addReminder(
                  ownerId: ownerId,
                  petId: '',
                  title: controller.text,
                  category: 'General',
                  dueAt: DateTime.now(),
                );

                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              } catch (e) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
