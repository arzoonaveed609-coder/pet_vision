import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/models/pet_model.dart';
import 'package:pet_vision/providers/pet_profile.dart';
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:pet_vision/screens/health/health_tracking_module.dart';
import 'package:pet_vision/screens/vaccination/vaccination_screens.dart';
import 'package:pet_vision/screens/ai_analysis/behavioral_history_screen.dart';
import 'package:pet_vision/screens/pet/edit_pet_screen.dart';
import 'package:pet_vision/screens/pet/pet_results_screen.dart';
import 'package:pet_vision/screens/pet/pet_widgets.dart';

class PetProfileScreen extends StatelessWidget {
  final String petId;
  final String petName;
  final String species;
  final String imageUrl;

  const PetProfileScreen({
    super.key,
    required this.petId,
    this.petName = '',
    this.species = '',
    this.imageUrl = '',
  });

  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: context.read<PetProvider>().watchPet(petId),
    builder: (context, snap) {
      if (snap.hasError) {
        return Scaffold(appBar: AppBar(), body: Center(child: Text('Could not load pet: ${snap.error}')));
      }
      if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
        return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator(color: pvPurple)));
      }
      if (snap.data?.exists != true) {
        return Scaffold(appBar: AppBar(), body: const Center(child: Text('This pet no longer exists.')));
      }
      final pet = PetModel.fromMap(petId, snap.data!.data()!);
      return _PetProfileView(pet: pet);
    },
  );
}

class _PetProfileView extends StatelessWidget {
  final PetModel pet;
  const _PetProfileView({required this.pet});

  void _edit(BuildContext c) =>
      Navigator.push(c, MaterialPageRoute(builder: (_) => EditPetScreen(pet: pet)));

  void _delete(BuildContext c) => Navigator.push(c, MaterialPageRoute(
      builder: (_) => DeletePetScreen(petId: pet.id, petName: pet.name, imageUrl: pet.imageUrl)));

  @override
  Widget build(BuildContext context) {
    final ownerId = FirebaseAuth.instance.currentUser?.uid ?? pet.ownerId;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pet Profile'),
          centerTitle: true,
          actions: [IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined, color: pvPurple), onPressed: () => _edit(context))],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Column(children: [
                const SizedBox(height: 6),
                PetCircleAvatar(url: pet.imageUrl, radius: 66),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(pet.name, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: pvInk)),
                  if (pet.gender.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Icon(pet.isMale ? Icons.male : Icons.female, color: pet.isMale ? const Color(0xFF3B5BDB) : const Color(0xFFD6336C)),
                  ],
                ]),
                Text([pet.type, pet.ageText].where((e) => e.isNotEmpty).join(' • '),
                    style: const TextStyle(color: Colors.black54, fontSize: 15)),
                const SizedBox(height: 14),
              ]),
            ),
            const SliverPersistentHeader(pinned: true, delegate: _TabsHeader()),
          ],
          body: TabBarView(children: [
            _ProfileTab(pet: pet, onEdit: () => _edit(context), onDelete: () => _delete(context)),
            _HealthTab(pet: pet, ownerId: ownerId),
          ]),
        ),
      ),
    );
  }
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  const _TabsHeader();
  @override
  double get minExtent => 52;
  @override
  double get maxExtent => 52;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Container(
    color: const Color(0xFFFAF9FE),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    child: Container(
      decoration: BoxDecoration(color: pvLavender, borderRadius: BorderRadius.circular(14)),
      child: TabBar(
        indicator: BoxDecoration(color: pvPurple, borderRadius: BorderRadius.circular(14)),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: pvPurple,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700),
        tabs: const [Tab(text: 'Profile'), Tab(text: 'Health Records')],
      ),
    ),
  );
  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate old) => false;
}

class _ProfileTab extends StatelessWidget {
  final PetModel pet;
  final VoidCallback onEdit, onDelete;
  const _ProfileTab({required this.pet, required this.onEdit, required this.onDelete});

  Widget _row(IconData icon, String label, Widget value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    child: Row(children: [
      Icon(icon, color: pvPurple, size: 21),
      const SizedBox(width: 12),
      Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
      Flexible(child: Align(alignment: Alignment.centerRight, child: value)),
    ]),
  );

  Widget _text(String v) => Text(v.isEmpty ? '—' : v, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600));

  @override
  Widget build(BuildContext context) {
    final ownerId = FirebaseAuth.instance.currentUser?.uid ?? '';
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
      Card(
        color: Colors.white, elevation: 0, margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFECE8F4))),
        child: Column(children: [
          _row(Icons.pets, 'Breed', _text(pet.breed)),
          const Divider(height: 1),
          _row(Icons.hourglass_bottom, 'Age', _text(pet.ageText)),
          const Divider(height: 1),
          _row(Icons.monitor_weight_outlined, 'Weight', _text(pet.weight.isEmpty ? '' : '${pet.weight} kg')),
          const Divider(height: 1),
          _row(Icons.wc_outlined, 'Gender', _text(pet.gender)),
          const Divider(height: 1),
          _row(Icons.vaccines_outlined, 'Vaccination', VaccinationStatusText(petId: pet.id)),
        ]),
      ),
      const SizedBox(height: 18),
      Text('About ${pet.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(pet.about.isEmpty ? 'No description yet. Tap Edit Profile to add one.' : pet.about,
          style: const TextStyle(color: Colors.black87, height: 1.4)),
      const SizedBox(height: 18),
      const Text('Care shortcuts', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      _Shortcut(icon: Icons.medical_information_outlined, title: 'Health information',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HealthTrackingScreen(ownerId: ownerId, petId: pet.id)))),
      _Shortcut(icon: Icons.vaccines_outlined, title: 'Vaccination schedule',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VaccinationScheduleScreen(petId: pet.id)))),
      _Shortcut(icon: Icons.history, title: 'Behaviour history',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BehavioralHistoryScreen(petId: pet.id)))),
      const SizedBox(height: 14),
      SizedBox(
        height: 52,
        child: ElevatedButton.icon(
          onPressed: onEdit, icon: const Icon(Icons.edit), label: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 52,
        child: OutlinedButton.icon(
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Delete Pet', style: TextStyle(fontWeight: FontWeight.w700)),
          style: OutlinedButton.styleFrom(foregroundColor: pvRed, side: const BorderSide(color: pvRed)),
        ),
      ),
    ]);
  }
}

class _Shortcut extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _Shortcut({required this.icon, required this.title, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white, elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFECE8F4))),
    child: ListTile(leading: Icon(icon, color: pvPurple), title: Text(title), trailing: const Icon(Icons.chevron_right), onTap: onTap),
  );
}

/// Medical records of THIS pet (same `medicalRecords` collection as the Health tab).
class _HealthTab extends StatelessWidget {
  final PetModel pet;
  final String ownerId;
  const _HealthTab({required this.pet, required this.ownerId});

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
    Row(children: [
      Expanded(child: ElevatedButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => AddMedicalRecordScreen(ownerId: ownerId, petId: pet.id))),
        icon: const Icon(Icons.add), label: const Text('Add Record'),
      )),
      const SizedBox(width: 10),
      Expanded(child: OutlinedButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => HealthTimelineScreen(ownerId: ownerId, petId: pet.id))),
        icon: const Icon(Icons.timeline), label: const Text('Timeline'),
      )),
    ]),
    const SizedBox(height: 14),
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('medicalRecords').where('ownerId', isEqualTo: ownerId).snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return Text('Unable to load records: ${snap.error}');
        if (!snap.hasData) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: pvPurple)));
        final docs = snap.data!.docs.where((d) => d.data()['petId'] == pet.id).toList()
          ..sort((a, b) => medicalDateOf(b.data()).compareTo(medicalDateOf(a.data())));
        if (docs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(28),
            child: Column(children: [
              const Icon(Icons.folder_open, size: 54, color: pvPurple),
              const SizedBox(height: 8),
              Text('No medical records for ${pet.name} yet.'),
            ]),
          );
        }
        return Column(children: docs.map((doc) {
          final d = doc.data();
          final dt = medicalDateOf(d);
          return Card(
            color: Colors.white, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFECE8F4))),
            child: ListTile(
              leading: const CircleAvatar(backgroundColor: pvLavender, child: Icon(Icons.medical_information, color: pvPurple)),
              title: Text('${d['recordType'] ?? 'Medical Record'}', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}'
                  '${'${d['notes'] ?? ''}'.isEmpty ? '' : ' • ${d['notes']}'}', maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => RecordDetailsScreen(ownerId: ownerId, recordId: doc.id))),
            ),
          );
        }).toList());
      },
    ),
  ]);
}
