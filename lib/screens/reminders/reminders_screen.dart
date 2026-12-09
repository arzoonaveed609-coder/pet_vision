import 'package:flutter/material.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class RemindersScreen extends StatelessWidget {
  final String ownerId;
  const RemindersScreen({super.key, required this.ownerId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),
      appBar: AppBar(title: const Text('Care Reminders')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF8061D3), Color(0xFF6046B0)]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('A little reminder goes a long way.', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                SizedBox(height: 5),
                Text('Keep your pet’s routine organised.', style: TextStyle(color: Colors.white70)),
              ])),
              Icon(Icons.notifications_active_outlined, color: Colors.white70, size: 48),
            ]),
          ),
          const SizedBox(height: 22),
          const Text('Reminder categories', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: pvInk)),
          const SizedBox(height: 10),
          const _ReminderTile(icon: Icons.vaccines_outlined, title: 'Vaccination', subtitle: 'Track upcoming vaccination dates'),
          const _ReminderTile(icon: Icons.medical_services_outlined, title: 'Vet appointments', subtitle: 'Keep clinic visits in mind'),
          const _ReminderTile(icon: Icons.medication_outlined, title: 'Medication', subtitle: 'Follow the schedule provided by your vet'),
          const _ReminderTile(icon: Icons.content_cut_outlined, title: 'Grooming', subtitle: 'Plan regular grooming and care'),
          const SizedBox(height: 14),
          const Text(
            'Reminder storage is not connected yet. No reminder data is being created or changed by this screen.',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const _ReminderTile({required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      leading: CircleAvatar(backgroundColor: pvLavender, child: Icon(icon, color: pvPurple)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle),
    ),
  );
}
