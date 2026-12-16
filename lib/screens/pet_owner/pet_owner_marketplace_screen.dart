
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/screens/pet_owner/my_request_screen.dart';
import 'my_request_screen.dart';
class PetOwnerMarketplaceScreen extends StatelessWidget {
  const PetOwnerMarketplaceScreen({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(length: 2, child: Scaffold(
    appBar: AppBar(title: const Text('Veterinary & Pet Services'), actions: [
      IconButton(tooltip: 'My requests', icon: const Icon(Icons.receipt_long),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyRequestsScreen()))),
    ], bottom: const TabBar(tabs: [
      Tab(icon: Icon(Icons.medical_services_outlined), text: 'Find a Vet'),
      Tab(icon: Icon(Icons.content_cut), text: 'Grooming & Boarding'),
    ])),
    body: const TabBarView(children: [_VetDirectory(), _ServiceDirectory()]),
  ));
}

class _VetDirectory extends StatelessWidget {
  const _VetDirectory();
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('users')
        .where('role', isEqualTo: 'veterinarian').where('verificationStatus', isEqualTo: 'approved').snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return Center(child: Text('Could not load veterinarians: ${snap.error}'));
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      if (snap.data!.docs.isEmpty) return const Center(child: Text('No verified veterinarians are available yet.'));
      return ListView(padding: const EdgeInsets.all(16), children: snap.data!.docs.map((doc) {
        final v = doc.data();
        return Card(child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.medical_services)),
          title: Text('${v['fullName'] ?? 'Veterinarian'}'),
          subtitle: Text('${v['qualification'] ?? 'Veterinary professional'} • ${v['experience'] ?? ''} experience'),
          trailing: IconButton(icon: const Icon(Icons.calendar_month), tooltip: 'Request appointment',
              onPressed: () => showDialog(context: context, builder: (_) => _AppointmentDialog(vetId: doc.id, vetName: '${v['fullName'] ?? 'Veterinarian'}'))),
        ));
      }).toList());
    },
  );
}

class _AppointmentDialog extends StatefulWidget {
  final String vetId, vetName;
  const _AppointmentDialog({required this.vetId, required this.vetName});
  @override
  State<_AppointmentDialog> createState() => _AppointmentDialogState();
}
class _AppointmentDialogState extends State<_AppointmentDialog> {
  final reason = TextEditingController();
  String? petId, petName;
  DateTime? date;
  bool saving = false;
  @override
  void dispose() { reason.dispose(); super.dispose(); }
  Future<void> submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || petId == null || date == null || reason.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select a pet, date and consultation reason.'))); return;
    }
    setState(() => saving = true);
    try {
      await FirebaseFirestore.instance.collection('appointments').add({
        'ownerId': user.uid, 'ownerName': user.displayName ?? user.email ?? 'Pet Owner',
        'veterinarianId': widget.vetId, 'veterinarianName': widget.vetName,
        'petId': petId, 'petName': petName, 'reason': reason.text.trim(),
        'appointmentDate': Timestamp.fromDate(date!), 'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Appointment request sent.'))); }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Request failed: $e'))); }
    finally { if (mounted) setState(() => saving = false); }
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Book with ${widget.vetName}'),
    content: SizedBox(width: 360, child: Column(mainAxisSize: MainAxisSize.min, children: [
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('pets').where('ownerId', isEqualTo: FirebaseAuth.instance.currentUser?.uid).snapshots(),
        builder: (context, snap) => DropdownButtonFormField<String>(
          value: petId, decoration: const InputDecoration(labelText: 'Select pet'),
          items: (snap.data?.docs ?? []).map((d) => DropdownMenuItem(value: d.id, child: Text('${d.data()['name'] ?? 'Pet'}'))).toList(),
          onChanged: (v) { setState(() { petId = v; petName = snap.data?.docs.firstWhere((d) => d.id == v).data()['name']?.toString(); }); },
        ),
      ),
      const SizedBox(height: 10),
      TextField(controller: reason, decoration: const InputDecoration(labelText: 'Reason for consultation')),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: () async {
        final d = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)), initialDate: DateTime.now().add(const Duration(days: 1)));
        if (d != null) setState(() => date = d);
      }, icon: const Icon(Icons.event), label: Text(date == null ? 'Choose appointment date' : '${date!.day}/${date!.month}/${date!.year}')),
    ])),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
      ElevatedButton(onPressed: saving ? null : submit, child: saving ? const CircularProgressIndicator() : const Text('Send request')),
    ],
  );
}

class _ServiceDirectory extends StatelessWidget {
  const _ServiceDirectory();
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('providerServices').where('available', isEqualTo: true).snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return Center(child: Text('Could not load services: ${snap.error}'));
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      if (snap.data!.docs.isEmpty) return const Center(child: Text('No grooming or boarding services listed yet.'));
      return ListView(padding: const EdgeInsets.all(16), children: snap.data!.docs.map((d) {
        final s = d.data();
        return Card(child: ListTile(
          leading: CircleAvatar(child: Icon(s['type'] == 'Boarding' ? Icons.hotel : Icons.content_cut)),
          title: Text('${s['name'] ?? 'Pet service'}'),
          subtitle: Text('${s['type'] ?? 'Service'} • Charge: ${s['charge'] ?? 'Ask provider'}\n${s['description'] ?? ''}'),
          isThreeLine: true,
          trailing: IconButton(icon: const Icon(Icons.send), tooltip: 'Request booking', onPressed: () => _book(context, d.id, s)),
        ));
      }).toList());
    },
  );
  Future<void> _book(BuildContext context, String serviceId, Map<String, dynamic> service) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final pets = await FirebaseFirestore.instance.collection('pets').where('ownerId', isEqualTo: user.uid).get();
    if (!context.mounted) return;
    if (pets.docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a pet profile before booking.'))); return;
    }
    String selected = pets.docs.first.id;
    final chosen = await showDialog<String>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, set) => AlertDialog(
      title: const Text('Select pet for booking'),
      content: DropdownButtonFormField<String>(value: selected,
          items: pets.docs.map((p) => DropdownMenuItem(value: p.id, child: Text('${p.data()['name'] ?? 'Pet'}'))).toList(),
          onChanged: (v) => set(() => selected = v ?? selected)),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ElevatedButton(onPressed: () => Navigator.pop(ctx, selected), child: const Text('Continue'))],
    )));
    if (chosen == null || !context.mounted) return;
    final pet = pets.docs.firstWhere((p) => p.id == chosen).data();
    try {
      await FirebaseFirestore.instance.collection('serviceBookings').add({
        'ownerId': user.uid, 'ownerName': user.displayName ?? user.email ?? 'Pet Owner',
        'providerId': service['providerId'], 'serviceId': serviceId,
        'serviceName': service['name'], 'serviceType': service['type'],
        'petId': chosen, 'petName': pet['name'] ?? 'Pet', 'charge': service['charge'],
        'status': 'pending', 'createdAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Booking request sent.')));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Booking failed: $e')));
    }
  }
}
