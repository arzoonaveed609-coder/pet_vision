import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class PetProfileScreen extends StatelessWidget {
  final String petId;
  final String petName;
  final String species;
  final String imageUrl;

  const PetProfileScreen({
    super.key,
    required this.petId,
    required this.petName,
    required this.species,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pet Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: imageUrl.isEmpty
                ? Container(height: 210, color: pvLavender, child: const Icon(Icons.pets, color: pvPurple, size: 72))
                : Image.network(imageUrl, height: 210, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(height: 210, color: pvLavender, child: const Icon(Icons.pets, color: pvPurple, size: 72))),
          ),
          const SizedBox(height: 18),
          Text(petName, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: pvInk)),
          Text(species, style: const TextStyle(color: Colors.black54, fontSize: 16)),
          const SizedBox(height: 20),
          const Text('Pet Information', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _InfoCard(petId: petId),
          const SizedBox(height: 18),
          const Text('Care shortcuts', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _Shortcut(icon: Icons.medical_information_outlined, title: 'Health information'),
          _Shortcut(icon: Icons.vaccines_outlined, title: 'Vaccination schedule'),
          _Shortcut(icon: Icons.history, title: 'Behaviour history'),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String petId;
  const _InfoCard({required this.petId});

  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('pets').doc(petId).snapshots(),
    builder: (context, snapshot) {
      final data = snapshot.data?.data() ?? {};
      return Card(
        color: Colors.white, elevation: 0,
        child: Column(children: [
          _InfoRow(label: 'Pet name', value: data['name']?.toString() ?? '—'),
          const Divider(height: 1),
          _InfoRow(label: 'Species / type', value: data['type']?.toString() ?? '—'),
          const Divider(height: 1),
          _InfoRow(label: 'Record ID', value: petId),
        ]),
      );
    },
  );
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(children: [
      Expanded(child: Text(label, style: const TextStyle(color: Colors.black54))),
      Flexible(child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600))),
    ]),
  );
}

class _Shortcut extends StatelessWidget {
  final IconData icon;
  final String title;
  const _Shortcut({required this.icon, required this.title});
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white, elevation: 0,
    child: ListTile(leading: Icon(icon, color: pvPurple), title: Text(title), trailing: const Icon(Icons.chevron_right)),
  );
}
