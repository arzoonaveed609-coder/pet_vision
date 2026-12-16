import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/screens/shared/role_widgets.dart';

class ServiceProviderDashboard extends StatelessWidget {
  final User user;
  final Map<String, dynamic> profile;
  const ServiceProviderDashboard({super.key, required this.user, required this.profile});

  @override
  Widget build(BuildContext context) {
    final approved = profile['verificationStatus'] == 'approved';
    return RoleScaffold(
      title: 'Service Provider Portal',
      subtitle: 'Welcome, ${profile['businessName'] ?? profile['fullName'] ?? 'Provider'}',
      icon: Icons.storefront_outlined,
      destinations: const ['Bookings', 'Services', 'Business Profile'],
      children: [
        VerificationBanner(approved: approved, role: 'Service provider'),
        const SectionTitle('Booking requests'),
        _BookingManager(providerId: user.uid, enabled: approved),
        const SectionTitle('Business profile'),
        InfoCard(items: {
          'Business': profile['businessName'] ?? '',
          'Owner': profile['fullName'] ?? '',
          'Verification': approved ? 'Verified' : 'Pending admin verification',
        }),
        const SectionTitle('Add a service'),
        _AddServiceForm(providerId: user.uid, enabled: approved),
        const SectionTitle('Your listed services'),
        _ProviderServices(providerId: user.uid),
      ],
    );
  }
}

class _BookingManager extends StatelessWidget {
  final String providerId; final bool enabled;
  const _BookingManager({required this.providerId, required this.enabled});
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('serviceBookings').where('providerId', isEqualTo: providerId).orderBy('createdAt', descending: true).snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return Text('Unable to load bookings: ${snap.error}');
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      if (snap.data!.docs.isEmpty) return const Card(child: ListTile(title: Text('No booking requests yet.')));
      return Column(children: snap.data!.docs.map((d) {
        final x = d.data(); final status = '${x['status'] ?? 'pending'}';
        return Card(child: ListTile(title: Text('${x['serviceName'] ?? 'Pet service'}'),
            subtitle: Text('Customer: ${x['ownerName'] ?? 'Pet owner'} • ${x['petName'] ?? 'Pet'}\nStatus: $status'),
            isThreeLine: true,
            trailing: enabled && status == 'pending' ? PopupMenuButton<String>(
              onSelected: (v) => d.reference.update({'status': v, 'updatedAt': FieldValue.serverTimestamp()}),
              itemBuilder: (_) => const [PopupMenuItem(value: 'accepted', child: Text('Accept')), PopupMenuItem(value: 'rejected', child: Text('Reject'))],
            ) : null));
      }).toList());
    },
  );
}

class _AddServiceForm extends StatefulWidget {
  final String providerId; final bool enabled;
  const _AddServiceForm({required this.providerId, required this.enabled});
  @override
  State<_AddServiceForm> createState() => _AddServiceFormState();
}

class _AddServiceFormState extends State<_AddServiceForm> {
  final name = TextEditingController(), description = TextEditingController(), charge = TextEditingController();
  String type = 'Grooming'; bool saving = false;
  @override
  void dispose() { name.dispose(); description.dispose(); charge.dispose(); super.dispose(); }
  Future<void> save() async {
    final amount = double.tryParse(charge.text.trim());
    if (name.text.trim().isEmpty || amount == null || amount < 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter service name and a valid charge.'))); return;
    }
    setState(() => saving = true);
    try {
      await FirebaseFirestore.instance.collection('providerServices').add({
        'providerId': widget.providerId, 'name': name.text.trim(), 'description': description.text.trim(),
        'type': type, 'charge': amount, 'available': true, 'createdAt': FieldValue.serverTimestamp(),
      });
      name.clear(); description.clear(); charge.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Service published.')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e'))); }
    finally { if (mounted) setState(() => saving = false); }
  }
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
    TextField(controller: name, enabled: widget.enabled, decoration: const InputDecoration(labelText: 'Service name')),
    const SizedBox(height: 10),
    DropdownButtonFormField<String>(value: type, decoration: const InputDecoration(labelText: 'Service type'),
        items: const [DropdownMenuItem(value: 'Grooming', child: Text('Grooming')), DropdownMenuItem(value: 'Boarding', child: Text('Boarding'))],
        onChanged: widget.enabled ? (v) => setState(() => type = v ?? 'Grooming') : null),
    const SizedBox(height: 10),
    TextField(controller: description, enabled: widget.enabled, decoration: const InputDecoration(labelText: 'Description')),
    const SizedBox(height: 10),
    TextField(controller: charge, enabled: widget.enabled, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Service charge')),
    const SizedBox(height: 12),
    SizedBox(width: double.infinity, child: ElevatedButton(onPressed: widget.enabled && !saving ? save : null,
        child: saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Publish service'))),
  ])));
}

class _ProviderServices extends StatelessWidget {
  final String providerId; const _ProviderServices({required this.providerId});
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('providerServices').where('providerId', isEqualTo: providerId).snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return Text('Unable to load services: ${snap.error}');
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      if (snap.data!.docs.isEmpty) return const Card(child: ListTile(title: Text('No services published.')));
      return Column(children: snap.data!.docs.map((d) => Card(child: ListTile(
          title: Text('${d.data()['name']}'), subtitle: Text('${d.data()['type']} • ${d.data()['charge']}'),
          trailing: Switch(value: d.data()['available'] == true, onChanged: (v) => d.reference.update({'available': v}),
          )))).toList());
    },
  );
}
