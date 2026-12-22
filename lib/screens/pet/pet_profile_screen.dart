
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
import 'package:pet_vision/screens/pet/pet_widgets.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';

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
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: context.read<PetProvider>().watchPet(petId),
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: Text('Could not load pet: ${snap.error}'),
            ),
          );
        }

        if (snap.connectionState == ConnectionState.waiting &&
            !snap.hasData) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: CircularProgressIndicator(
                color: pvPurple,
              ),
            ),
          );
        }

        if (snap.data?.exists != true) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: Text('This pet no longer exists.'),
            ),
          );
        }

        final pet = PetModel.fromMap(
          petId,
          snap.data!.data()!,
        );

        return _PetProfileView(pet: pet);
      },
    );
  }
}

// =====================================================
// PET PROFILE VIEW
// =====================================================

class _PetProfileView extends StatelessWidget {
  final PetModel pet;

  const _PetProfileView({
    required this.pet,
  });

  void _edit(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditPetScreen(pet: pet),
      ),
    );
  }

  // =====================================================
  // DELETE PET WITH CONFIRMATION
  // =====================================================

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: pvRed,
                size: 27,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Delete Pet?',
                  style: TextStyle(
                    color: pvInk,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to delete ${pet.name}?',
            style: const TextStyle(
              fontSize: 15,
              height: 1.5,
              color: Colors.black87,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: pvRed,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to delete this pet.'),
        ),
      );
      return;
    }

    try {
      // Delete only the selected pet document.
      await FirebaseFirestore.instance
          .collection('pets')
          .doc(pet.id)
          .delete();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${pet.name} deleted successfully.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      // Return to the previous screen.
      Navigator.of(context).pop();
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not delete pet: $e',
          ),
          backgroundColor: pvRed,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pet Profile'),
          centerTitle: true,
          actions: [
            // EDIT ICON
            IconButton(
              tooltip: 'Edit Pet',
              icon: const Icon(
                Icons.edit_outlined,
                color: pvPurple,
              ),
              onPressed: () => _edit(context),
            ),

            // DELETE ICON
            IconButton(
              tooltip: 'Delete Pet',
              icon: const Icon(
                Icons.delete_outline,
                color: pvRed,
              ),
              onPressed: () => _delete(context),
            ),

            const SizedBox(width: 5),
          ],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  const SizedBox(height: 6),

                  PetCircleAvatar(
                    url: pet.imageUrl,
                    radius: 66,
                  ),

                  const SizedBox(height: 12),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        pet.name,
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                          color: pvInk,
                        ),
                      ),

                      if (pet.gender.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Icon(
                          pet.isMale
                              ? Icons.male
                              : Icons.female,
                          color: pet.isMale
                              ? const Color(0xFF3B5BDB)
                              : const Color(0xFFD6336C),
                        ),
                      ],
                    ],
                  ),

                  Text(
                    [
                      pet.type,
                      pet.ageText,
                    ].where((e) => e.isNotEmpty).join(' • '),
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 15,
                    ),
                  ),

                  const SizedBox(height: 14),
                ],
              ),
            ),

            const SliverPersistentHeader(
              pinned: true,
              delegate: _TabsHeader(),
            ),
          ],
          body: TabBarView(
            children: [
              _ProfileTab(
                pet: pet,
                onEdit: () => _edit(context),
                onDelete: () => _delete(context),
              ),

              _HealthTab(
                petId: pet.id,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// PROFILE AND HEALTH TABS HEADER
// =====================================================

class _TabsHeader extends SliverPersistentHeaderDelegate {
  const _TabsHeader();

  @override
  double get minExtent => 52;

  @override
  double get maxExtent => 52;

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return Container(
      color: const Color(0xFFFAF9FE),
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 6,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: pvLavender,
          borderRadius: BorderRadius.circular(14),
        ),
        child: TabBar(
          indicator: BoxDecoration(
            color: pvPurple,
            borderRadius: BorderRadius.circular(14),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: Colors.white,
          unselectedLabelColor: pvPurple,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
          ),
          tabs: const [
            Tab(text: 'Profile'),
            Tab(text: 'Health Records'),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(
      covariant _TabsHeader oldDelegate,
      ) => false;
}

// =====================================================
// PROFILE TAB
// =====================================================

class _ProfileTab extends StatelessWidget {
  final PetModel pet;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProfileTab({
    required this.pet,
    required this.onEdit,
    required this.onDelete,
  });

  Widget _row(
      IconData icon,
      String label,
      Widget value,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 13,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: pvPurple,
            size: 21,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: value,
            ),
          ),
        ],
      ),
    );
  }

  Widget _text(String value) {
    return Text(
      value.isEmpty ? '—' : value,
      textAlign: TextAlign.end,
      style: const TextStyle(
        fontWeight: FontWeight.w600,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ownerId =
        FirebaseAuth.instance.currentUser?.uid ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        20,
        8,
        20,
        28,
      ),
      children: [
        // PET INFORMATION CARD
        Card(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(
              color: Color(0xFFECE8F4),
            ),
          ),
          child: Column(
            children: [
              _row(
                Icons.pets,
                'Breed',
                _text(pet.breed),
              ),

              const Divider(height: 1),

              _row(
                Icons.hourglass_bottom,
                'Age',
                _text(pet.ageText),
              ),

              const Divider(height: 1),

              _row(
                Icons.monitor_weight_outlined,
                'Weight',
                _text(
                  pet.weight.isEmpty
                      ? ''
                      : '${pet.weight} kg',
                ),
              ),

              const Divider(height: 1),

              _row(
                Icons.wc_outlined,
                'Gender',
                _text(pet.gender),
              ),

              const Divider(height: 1),

              _row(
                Icons.vaccines_outlined,
                'Vaccination',
                VaccinationStatusText(
                  petId: pet.id,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // ABOUT PET
        Text(
          'About ${pet.name}',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          pet.about.isEmpty
              ? 'No description yet. Tap Edit Profile to add one.'
              : pet.about,
          style: const TextStyle(
            color: Colors.black87,
            height: 1.4,
          ),
        ),

        const SizedBox(height: 18),

        // CARE SHORTCUTS
        const Text(
          'Care shortcuts',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: 6),

        _Shortcut(
          icon: Icons.medical_information_outlined,
          title: 'Health information',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => HealthTrackingScreen(
                  ownerId: ownerId,
                  petId: pet.id,
                ),
              ),
            );
          },
        ),

        _Shortcut(
          icon: Icons.vaccines_outlined,
          title: 'Vaccination schedule',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => VaccinationScheduleScreen(
                  petId: pet.id,
                ),
              ),
            );
          },
        ),

        _Shortcut(
          icon: Icons.history,
          title: 'Behaviour history',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BehavioralHistoryScreen(
                  petId: pet.id,
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 14),

        // EDIT PROFILE BUTTON
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit),
            label: const Text(
              'Edit Profile',
              style: TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // DELETE PET BUTTON
        SizedBox(
          height: 52,
          child: OutlinedButton.icon(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
            label: const Text(
              'Delete Pet',
              style: TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: pvRed,
              side: const BorderSide(
                color: pvRed,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// =====================================================
// CARE SHORTCUT WIDGET
// =====================================================

class _Shortcut extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _Shortcut({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(
          color: Color(0xFFECE8F4),
        ),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: pvPurple,
        ),
        title: Text(title),
        trailing: const Icon(
          Icons.chevron_right,
        ),
        onTap: onTap,
      ),
    );
  }
}

// =====================================================
// HEALTH RECORDS TAB
// =====================================================

class _HealthTab extends StatelessWidget {
  final String petId;

  const _HealthTab({
    required this.petId,
  });

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Center(
        child: Text(
          'Please login to view health records.',
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('medicalRecords')
          .where('ownerId', isEqualTo: uid)
          .where('petId', isEqualTo: petId)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Could not load health records: ${snap.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              color: pvPurple,
            ),
          );
        }

        final docs = snap.data!.docs.toList()
          ..sort((a, b) {
            final dateA = tsToDate(
              a.data()['createdAt'] ?? a.data()['date'],
            ) ?? DateTime(2000);

            final dateB = tsToDate(
              b.data()['createdAt'] ?? b.data()['date'],
            ) ?? DateTime(2000);

            return dateB.compareTo(dateA);
          });

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            18,
            12,
            18,
            24,
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: pvLavender,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.medical_information_outlined,
                    color: pvPurple,
                    size: 34,
                  ),
                  const SizedBox(width: 14),
                  Text(
                    '${docs.length} health record${docs.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text(
                    'No health records yet.',
                  ),
                ),
              ),

            for (final doc in docs.take(8))
              Card(
                elevation: 0,
                color: Colors.white,
                child: ListTile(
                  leading: const Icon(
                    Icons.healing,
                    color: pvPurple,
                  ),
                  title: Text(
                    '${doc.data()['diagnosis'] ?? doc.data()['recordType'] ?? 'Record'}',
                  ),
                  subtitle: Text(
                    _recordDate(
                      doc.data()['createdAt'] ?? doc.data()['date'],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  String _recordDate(dynamic value) {
    final date = tsToDate(value);

    if (date == null) return '';

    return fmtDateShort(date);
  }
}
