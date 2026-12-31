
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pet_vision/providers/navigation_provider.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/vaccination/vaccination_reports_screen.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

// =====================================================
// PETVISION MENU SCREEN
// =====================================================

class PetVisionMenuScreen extends StatefulWidget {
  final String selected;

  const PetVisionMenuScreen({
    super.key,
    this.selected = 'vaccination',
  });

  @override
  State<PetVisionMenuScreen> createState() =>
      _PetVisionMenuScreenState();
}

class _PetVisionMenuScreenState extends State<PetVisionMenuScreen> {
  late String _selected = widget.selected;

  void _open(String key) {
    setState(() => _selected = key);

    switch (key) {
      case 'dashboard':
        Navigator.of(context).popUntil((route) => route.isFirst);
        break;

      case 'vaccination':
      case 'reports':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const VaccinationHomeScreen(),
          ),
        );
        break;

      case 'settings':
        context.read<NavigationProvider>().select(4);
        Navigator.of(context).popUntil((route) => route.isFirst);
        break;

      case 'about':
        showAboutDialog(
          context: context,
          applicationName: 'PetVision',
          applicationVersion: '1.0.0',
          applicationIcon: const Icon(
            Icons.pets,
            color: pvPurple,
            size: 36,
          ),
          children: const [
            Text('Smart Care. Healthy Paws.'),
          ],
        );
        break;
    }
  }

  Widget _item(String key, String label, IconData icon) {
    final selected = _selected == key;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => _open(key),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            color: selected ? pvPurple : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE8E3F2),
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? Colors.white : pvPurple,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : pvInk,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.arrow_forward,
                  color: Colors.white70,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1EEFB),
      bottomNavigationBar: PvBottomBar(
        items: [
          PvBarItem('Home', Icons.home_outlined, 0),
          PvBarItem('Pets', Icons.pets_outlined, 1),
          PvBarItem('Health', Icons.favorite_border, 2),
          PvBarItem('Profile', Icons.person_outline, 4),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back),
              ),
            ),

            const Center(
              child: Icon(
                Icons.pets,
                color: pvPurple,
                size: 54,
              ),
            ),

            const Center(
              child: Text(
                'PetVision',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: pvPurple,
                ),
              ),
            ),

            const Center(
              child: Text(
                'Smart Care. Healthy Paws.',
                style: TextStyle(fontSize: 12),
              ),
            ),

            const SizedBox(height: 22),

            _item('dashboard', 'Dashboard', Icons.home_rounded),

            _item(
              'vaccination',
              'Vaccination Management',
              Icons.vaccines,
            ),

            _item('reports', 'Reports', Icons.bar_chart_rounded),
            _item('settings', 'Settings', Icons.settings),
            _item('about', 'About', Icons.info),

            const SizedBox(height: 18),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                CircleAvatar(
                  radius: 46,
                  backgroundColor: Color(0xFFFFE6B8),
                  child: Icon(
                    Icons.pets,
                    size: 46,
                    color: Color(0xFFC9852B),
                  ),
                ),
                SizedBox(width: 10),
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Color(0xFFE2DDF0),
                  child: Icon(
                    Icons.pets,
                    size: 34,
                    color: Color(0xFF6B6485),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// VACCINATION HOME SCREEN
// ONE PET DROPDOWN + TWO HORIZONTAL BUTTONS
// =====================================================

class VaccinationHomeScreen extends StatefulWidget {
  const VaccinationHomeScreen({super.key});

  @override
  State<VaccinationHomeScreen> createState() =>
      _VaccinationHomeScreenState();
}

class _VaccinationHomeScreenState extends State<VaccinationHomeScreen> {
  String? _selectedPetId;

  static const Color purple = Color(0xFF7044D5);
  static const Color darkPurple = Color(0xFF432477);
  static const Color lavender = Color(0xFFF0E7FF);
  static const Color background = Color(0xFFFAF6FF);

  void _openSchedule(String petId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VaccinationScheduleScreen(petId: petId),
      ),
    );
  }

  void _openReports(String petId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReportsScreen(petId: petId),
      ),
    );
  }

  String _petName(Map<String, dynamic> data) {
    return (data['name'] ?? data['petName'] ?? 'Pet').toString();
  }

  Widget _actionButton({
    required IconData icon,
    required String title,
    required VoidCallback? onTap,
    required bool filled,
  }) {
    return Expanded(
      child: SizedBox(
        height: 112,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            backgroundColor: filled
                ? purple
                : Colors.transparent,
            foregroundColor: filled
                ? Colors.white
                : purple,
            disabledForegroundColor: purple.withOpacity(0.35),
            disabledBackgroundColor: lavender,
            side: BorderSide(
              color: purple,
              width: filled ? 0 : 2,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 36),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: purple,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Vaccination Management',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 21,
          ),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(28),
          ),
        ),
      ),
      body: user == null
          ? const Center(
        child: Text('Please sign in to continue.'),
      )
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('pets')
            .where('ownerId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load pets.'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: purple,
              ),
            );
          }

          final pets = snapshot.data?.docs ?? [];

          if (pets.isEmpty) {
            return const Center(
              child: Text(
                'No pets found. Please add a pet first.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: darkPurple,
                  fontSize: 16,
                ),
              ),
            );
          }

          // Selected pet ko validate karein.
          // Koi pet automatically select nahi hoga.
          final String? selectedPetId = pets.any(
                (pet) => pet.id == _selectedPetId,
          )
              ? _selectedPetId
              : null;

          return Stack(
            children: [
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 100,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE9D9FF),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.elliptical(220, 65),
                    ),
                  ),
                ),
              ),

              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  28,
                  20,
                  35,
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.pets,
                      color: purple,
                      size: 100,
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Select a pet to view their\nvaccination information',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: darkPurple,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),

                    const SizedBox(height: 35),

                    // =================================
                    // ACTUAL PET DROPDOWN
                    // =================================

                    DropdownButtonFormField<String>(
                      value: selectedPetId,
                      isExpanded: true,
                      hint: const Text(
                        'Select Your Pet',
                        style: TextStyle(
                          color: purple,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.pets,
                          color: purple,
                          size: 30,
                        ),
                        filled: true,
                        fillColor: lavender,
                        contentPadding:
                        const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(25),
                          borderSide: const BorderSide(
                            color: Color(0xFF9B70DC),
                            width: 2,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(25),
                          borderSide: const BorderSide(
                            color: purple,
                            width: 2,
                          ),
                        ),
                      ),
                      items: pets.map((pet) {
                        final data = pet.data();

                        return DropdownMenuItem<String>(
                          value: pet.id,
                          child: Text(
                            _petName(data),
                            style: const TextStyle(
                              color: darkPurple,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedPetId = value;
                        });
                      },
                    ),

                    const SizedBox(height: 48),

                    // =================================
                    // ACTION BUTTONS
                    // =================================

                    Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        _actionButton(
                          icon: Icons.calendar_month,
                          title: 'Vaccination\nSchedule',
                          filled: true,
                          onTap: selectedPetId == null
                              ? null
                              : () => _openSchedule(
                            selectedPetId,
                          ),
                        ),

                        const SizedBox(width: 12),

                        _actionButton(
                          icon: Icons.bar_chart,
                          title: 'Vaccination\nReports',
                          filled: false,
                          onTap: selectedPetId == null
                              ? null
                              : () => _openReports(
                            selectedPetId,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 110),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// =====================================================
// VACCINATION SCHEDULE SCREEN
// =====================================================

class VaccinationScheduleScreen extends StatelessWidget {
  final String petId;

  const VaccinationScheduleScreen({
    super.key,
    required this.petId,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Vaccination Schedule'),
        ),
        body: const Center(
          child: Text('Please sign in again.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),
      appBar: AppBar(
        title: const Text(
          'Vaccination Schedule',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('vaccinationRecommendations')
            .where('ownerId', isEqualTo: user.uid)
            .where('petId', isEqualTo: petId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load vaccination schedule.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: pvPurple,
              ),
            );
          }

          final recommendations = snapshot.data!.docs.where((doc) {
            final source =
            (doc.data()['recommendationSource'] ?? '')
                .toString()
                .trim()
                .toLowerCase();

            return source == 'appointment';
          }).toList();

          recommendations.sort((a, b) {
            final dateA = _vaccinationDate(
              a.data()['recommendedDate'],
            );

            final dateB = _vaccinationDate(
              b.data()['recommendedDate'],
            );

            return (dateA ?? DateTime(2000))
                .compareTo(dateB ?? DateTime(2000));
          });

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 25),
            children: [
              const Text(
                'Veterinarian Recommendations',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: pvInk,
                ),
              ),

              const SizedBox(height: 7),

              const Text(
                'Vaccination information recommended by your veterinarian.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 18),

              if (recommendations.isEmpty)
                Card(
                  elevation: 0,
                  color: pvLavender,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          Icons.medical_services_outlined,
                          color: pvPurple,
                          size: 42,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No vaccination recommendations yet.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: pvInk,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Recommendations from your veterinarian will appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...recommendations.map((doc) {
                  final data = doc.data();

                  final vaccine =
                  (data['vaccine'] ?? 'Vaccine').toString();

                  final veterinarian =
                  (data['veterinarianName'] ?? 'Not provided')
                      .toString();

                  final notes =
                  (data['notes'] ?? '').toString().trim();

                  final date = _vaccinationDate(
                    data['recommendedDate'],
                  );

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: const Color(0xFFDCD3F3),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(.035),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: pvLavender,
                              child: Icon(
                                Icons.vaccines_outlined,
                                color: pvPurple,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                vaccine,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: pvInk,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const Divider(height: 25),

                        _VaccinationInfoRow(
                          label: 'Recommended Date',
                          value: date == null
                              ? 'Not provided'
                              : fmtDateShort(date),
                        ),

                        _VaccinationInfoRow(
                          label: 'Recommended By',
                          value: veterinarian,
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          'Vet Notes',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: pvInk,
                          ),
                        ),

                        const SizedBox(height: 7),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: pvLavender.withOpacity(.55),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            notes.isEmpty
                                ? 'No notes provided.'
                                : notes,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

// =====================================================
// VACCINATION INFORMATION ROW
// =====================================================

class _VaccinationInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _VaccinationInfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: pvInk,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// DATE CONVERSION HELPER
// =====================================================

DateTime? _vaccinationDate(dynamic value) {
  if (value is Timestamp) {
    return value.toDate();
  }

  if (value is DateTime) {
    return value;
  }

  if (value is String) {
    return DateTime.tryParse(value);
  }

  return null;
}
