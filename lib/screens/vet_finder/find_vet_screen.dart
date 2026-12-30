import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/models/appointment_model.dart';
import 'package:pet_vision/models/vaccination_model.dart';
import 'package:pet_vision/screens/vet_finder/appointment_flow_screens.dart';
import 'package:pet_vision/screens/vaccination/vaccination_screens.dart';
import 'package:pet_vision/screens/vaccination/vaccination_reports_screen.dart';

import 'package:pet_vision/models/vet_info.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/vet_finder/vet_profile_screen.dart';
import 'package:pet_vision/services/location_service.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

class FindVetScreen extends StatefulWidget {
  final bool embedded;

  const FindVetScreen({
    super.key,
    this.embedded = false,
  });

  @override
  State<FindVetScreen> createState() => _FindVetScreenState();
}

class _FindVetScreenState extends State<FindVetScreen> {
  final TextEditingController _search = TextEditingController();

  bool _locating = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _useLocation() async {
    setState(() => _locating = true);

    try {
      final loc = await LocationService.current();

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NearbyVetsScreen(
            lat: loc.lat,
            lng: loc.lng,
            label: loc.label,
          ),
        ),
      );
    } on LocationException catch (e) {
      if (mounted) pvSnack(context, e.message);
    } catch (e) {
      if (mounted) {
        pvSnack(context, 'Could not get your location: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  void _searchCity() {
    final q = _search.text.trim();

    if (q.isEmpty) {
      pvSnack(context, 'Enter a city or area to search.');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NearbyVetsScreen(
          label: q,
          query: q,
        ),
      ),
    );
  }

  void _openAppointments() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const OwnerAppointmentsScreen(),
      ),
    );
  }

  void _openVaccinations() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const OwnerVaccinationsScreen(),
      ),
    );
  }

  void _openNearbyVeterinarians() {
    _useLocation();
  }

  // =====================================================
  // FIND VET FEATURE CARD
  // =====================================================

  Widget _featureCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          height: 140,
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: const Color(0xFFE5DDF2)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF7552B5).withOpacity(0.07),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0EAF9),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF7552B5),
                  size: 23,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Center(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: pvInk,
                      fontSize: 11.5,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                color: Color(0xFF7552B5),
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // FIND VET SCREEN
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (!widget.embedded)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: pvInk,
                  ),
                ),
              ),

            if (!widget.embedded) const SizedBox(height: 2),

            // LOCATION SEARCH CARD
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(21),
                border: Border.all(color: const Color(0xFFE9E3F2)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7552B5).withOpacity(0.06),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(
                        Icons.location_on_outlined,
                        color: Color(0xFF7552B5),
                        size: 22,
                      ),
                      SizedBox(width: 9),
                      Text(
                        'Find Vets Near Me',
                        style: TextStyle(
                          color: pvInk,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _locating ? null : _useLocation,
                      icon: _locating
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.my_location_rounded, size: 19),
                      label: Text(
                        _locating
                            ? 'Getting Current Location...'
                            : 'Use My Current Location',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7552B5),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                        const Color(0xFF9A84C4),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),

                  const SizedBox(height: 17),
                  const Text(
                    'Search by City or Area',
                    style: TextStyle(
                      color: pvInk,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 9),

                  TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _searchCity(),
                    decoration: InputDecoration(
                      hintText: 'Enter city, area or clinic location',
                      hintStyle: const TextStyle(
                        color: Color(0xFF8D849A),
                        fontSize: 12.5,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF8063B2),
                      ),
                      suffixIcon: IconButton(
                        tooltip: 'Search',
                        icon: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Color(0xFF7552B5),
                        ),
                        onPressed: _searchCity,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFFAF9FC),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 15,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(
                          color: Color(0xFFE7E0F0),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(
                          color: Color(0xFFE7E0F0),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(
                          color: Color(0xFF7552B5),
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 17),

            // THREE EQUAL ACTION BOXES IN ONE ROW
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _featureCard(
                    icon: Icons.calendar_month_rounded,
                    title: 'My Appointments',
                    onTap: _openAppointments,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _featureCard(
                    icon: Icons.vaccines_outlined,
                    title: 'Vaccinations',
                    onTap: _openVaccinations,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _featureCard(
                    icon: Icons.medical_services_outlined,
                    title: 'Nearby Verified Veterinarians',
                    onTap: _openNearbyVeterinarians,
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
// MAP PREVIEW
// Kept in file for compatibility; no longer displayed.
// =====================================================

class _MapPreview extends StatelessWidget {
  const _MapPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: const Color(0xFFDCEFF0),
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _RoadsPainter(),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: pvTeal,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.pets,
              color: Colors.white,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// MAP ROADS PAINTER
// =====================================================

class _RoadsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.85)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(0, size.height * 0.3),
      Offset(size.width, size.height * 0.55),
      paint,
    );

    canvas.drawLine(
      Offset(size.width * 0.25, 0),
      Offset(size.width * 0.4, size.height),
      paint,
    );

    canvas.drawLine(
      Offset(size.width * 0.75, 0),
      Offset(size.width * 0.6, size.height),
      paint,
    );

    canvas.drawLine(
      Offset(0, size.height * 0.85),
      Offset(size.width, size.height * 0.8),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

// =====================================================
// SCREEN 2: NEARBY VETERINARIANS
// =====================================================

class NearbyVetsScreen extends StatefulWidget {
  final double? lat;
  final double? lng;
  final String label;
  final String? query;

  const NearbyVetsScreen({
    super.key,
    this.lat,
    this.lng,
    required this.label,
    this.query,
  });

  @override
  State<NearbyVetsScreen> createState() =>
      _NearbyVetsScreenState();
}

class _NearbyVetsScreenState extends State<NearbyVetsScreen> {
  late final TextEditingController _loc =
  TextEditingController(text: widget.label);

  double? _lat;
  double? _lng;
  String? _query;

  String _sort = 'distance';
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();

    _lat = widget.lat;
    _lng = widget.lng;
    _query = widget.query;
  }

  @override
  void dispose() {
    _loc.dispose();
    super.dispose();
  }

  // =====================================================
  // REFRESH LOCATION
  // =====================================================

  Future<void> _refresh() async {
    if (_lat == null) {
      setState(() {});
      return;
    }

    setState(() => _refreshing = true);

    try {
      final r = await LocationService.current();

      if (!mounted) return;

      setState(() {
        _lat = r.lat;
        _lng = r.lng;
        _loc.text = r.label;
      });
    } on LocationException catch (e) {
      if (mounted) pvSnack(context, e.message);
    } catch (e) {
      if (mounted) {
        pvSnack(context, 'Could not refresh location: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  // =====================================================
  // SEARCH CITY / AREA
  // =====================================================

  void _typedSearch(String value) {
    final q = value.trim();

    if (q.isEmpty) return;

    setState(() {
      _lat = null;
      _lng = null;
      _query = q;
      _sort = 'rating';
    });
  }

  // =====================================================
  // SORT FILTER
  // =====================================================

  void _openFilter() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Sort by',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              for (final option in const [
                ['distance', 'Nearest first'],
                ['rating', 'Highest rated'],
              ])
                ListTile(
                  leading: Icon(
                    _sort == option[0]
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: pvTeal,
                  ),
                  title: Text(option[1]),
                  onTap: () {
                    setState(() => _sort = option[0]);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  // =====================================================
  // PREPARE VETERINARIAN DATA
  // =====================================================

  List<VetInfo> _prepare(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    var vets = docs.map(VetInfo.fromDoc).toList();

    for (final vet in vets) {
      if (_lat != null &&
          _lng != null &&
          vet.lat != null &&
          vet.lng != null) {
        vet.distanceKm = LocationService.distanceKm(
          _lat!,
          _lng!,
          vet.lat!,
          vet.lng!,
        );
      }
    }

    final q = _query?.toLowerCase();

    if (q != null && q.isNotEmpty) {
      final terms = q
          .split(RegExp(r'[,\s]+'))
          .where((term) => term.isNotEmpty)
          .toList();

      vets = vets.where((vet) {
        final hay =
        '${vet.city} ${vet.clinic} ${vet.name}'.toLowerCase();

        return terms.any(hay.contains);
      }).toList();
    }

    if (_sort == 'rating') {
      vets.sort(
            (a, b) => (b.rating ?? -1).compareTo(a.rating ?? -1),
      );
    } else {
      vets.sort(
            (a, b) => (a.distanceKm ?? 1e9)
            .compareTo(b.distanceKm ?? 1e9),
      );
    }

    return vets;
  }

  // =====================================================
  // BUILD NEARBY VETS SCREEN
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4FAFA),
        centerTitle: true,
        title: const Text(
          'Nearby Verified Veterinarians',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Sort',
            icon: const Icon(Icons.filter_list),
            onPressed: _openFilter,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _loc,
              textInputAction: TextInputAction.search,
              onSubmitted: _typedSearch,
              decoration: InputDecoration(
                hintText: 'Search by City / Area',
                prefixIcon: const Icon(
                  Icons.location_on,
                  color: pvTeal,
                ),
                suffixIcon: _refreshing
                    ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                )
                    : IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _refresh,
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('providerServices')
                  .where('role', isEqualTo: 'veterinarian')
                  .where(
                'verificationStatus',
                isEqualTo: 'approved',
              )
                  .where('available', isEqualTo: true)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Could not load veterinarians: ${snap.error}',
                      ),
                    ),
                  );
                }

                if (!snap.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: pvTeal,
                    ),
                  );
                }

                final vets = _prepare(snap.data!.docs);

                if (vets.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No verified veterinarians found for this location.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    24,
                  ),
                  itemCount: vets.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    return _VetCard(vet: vets[i]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// VETERINARIAN CARD
// =====================================================

class _VetCard extends StatelessWidget {
  final VetInfo vet;

  const _VetCard({required this.vet});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFDCEBEC),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 86,
              height: 110,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  vet.photoUrl.isNotEmpty
                      ? Image.network(
                    vet.photoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return Container(
                        color: pvTealSoft,
                        child: const Icon(
                          Icons.person,
                          color: pvTeal,
                          size: 40,
                        ),
                      );
                    },
                  )
                      : Container(
                    color: pvTealSoft,
                    child: const Icon(
                      Icons.person,
                      color: pvTeal,
                      size: 40,
                    ),
                  ),
                  if (vet.isVerified)
                    const Positioned(
                      right: 4,
                      top: 4,
                      child: Icon(
                        Icons.verified,
                        color: pvGreen,
                        size: 20,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vet.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: pvInk,
                  ),
                ),
                Text(
                  vet.clinic,
                  style: const TextStyle(
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Qualification: ${vet.qualification}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
                Text(
                  'Experience: ${vet.experienceText}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
                Text(
                  'City: ${vet.city}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(
                      Icons.star,
                      color: Color(0xFFF5B301),
                      size: 17,
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        vet.ratingText,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                if (vet.distanceKm != null)
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: Colors.black45,
                        size: 17,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${vet.distanceKm!.toStringAsFixed(1)} km',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              VetProfileScreen(vet: vet),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pvTeal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('View Profile'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// OWNER APPOINTMENTS ONLY
// This screen intentionally reads only the appointments collection.
// Service bookings and vaccination tabs are not shown here.
// =====================================================

class OwnerAppointmentsScreen extends StatelessWidget {
  const OwnerAppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),
      appBar: AppBar(
        title: const Text('My Appointments'),
        backgroundColor: const Color(0xFFFAF9FE),
        foregroundColor: pvInk,
        elevation: 0,
      ),
      body: uid == null
          ? const Center(child: Text('Please login first.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('appointments')
            .where('ownerId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Could not load appointments: ${snap.error}'),
              ),
            );
          }

          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF7552B5),
              ),
            );
          }

          final docs = snap.data!.docs.toList();
          docs.sort((a, b) {
            final aDate = a.data()['date'] ??
                a.data()['appointmentDate'];
            final bDate = b.data()['date'] ??
                b.data()['appointmentDate'];

            DateTime? toDate(dynamic value) {
              if (value is Timestamp) return value.toDate();
              if (value is DateTime) return value;
              return null;
            }

            return (toDate(bDate) ?? DateTime(2000))
                .compareTo(toDate(aDate) ?? DateTime(2000));
          });

          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No veterinarian appointments yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final appointment =
              AppointmentModel.fromMap(doc.id, data);

              final when = appointment.date == null
                  ? ''
                  : '\n${fmtDateShort(appointment.date!)} • '
                  '${data['timeSlot'] ?? fmtClock(appointment.date!)}';

              return Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: const BorderSide(
                    color: Color(0xFFE8E2F0),
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0EAF9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      color: Color(0xFF7552B5),
                    ),
                  ),
                  title: Text(
                    '${appointment.petName} with '
                        '${appointment.veterinarianName}',
                    style: const TextStyle(
                      color: pvInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${appointment.reason}$when',
                  ),
                  isThreeLine: when.isNotEmpty,
                  trailing: StatusChip(
                    label: statusLabel(appointment.status),
                    color: statusColor(appointment.status),
                  ),
                  onTap: () => openAppointment(
                    context,
                    doc.id,
                    appointment.status,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// =====================================================
// OWNER VACCINATIONS ONLY
// Includes veterinarian recommendations, pet schedules and reports.
// =====================================================

class OwnerVaccinationsScreen extends StatelessWidget {
  const OwnerVaccinationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),
      appBar: AppBar(
        title: const Text('Vaccinations'),
        backgroundColor: const Color(0xFFFAF9FE),
        foregroundColor: pvInk,
        elevation: 0,
      ),
      body: uid == null
          ? const Center(child: Text('Please login first.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('pets')
            .where('ownerId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Could not load pets: ${snap.error}'),
              ),
            );
          }

          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF7552B5),
              ),
            );
          }

          final pets = snap.data!.docs;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Veterinarian Recommendations',
                style: TextStyle(
                  color: pvInk,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              _OwnerVaccinationRecommendations(ownerId: uid),
              const SizedBox(height: 22),
              const Text(
                'Vaccination Management',
                style: TextStyle(
                  color: pvInk,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              if (pets.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.pets,
                        size: 52,
                        color: Color(0xFF7552B5),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No pets added yet.',
                        style: TextStyle(fontSize: 16),
                      ),
                      SizedBox(height: 5),
                      Text('Add a pet to manage its vaccinations.'),
                    ],
                  ),
                )
              else
                for (final pet in pets)
                  _OwnerVaccinationPetCard(
                    petId: pet.id,
                    petData: pet.data(),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _OwnerVaccinationRecommendations extends StatelessWidget {
  final String ownerId;

  const _OwnerVaccinationRecommendations({
    required this.ownerId,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('vaccinationRecommendations')
          .where('ownerId', isEqualTo: ownerId)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Text('Could not load recommendations: ${snap.error}');
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF7552B5),
            ),
          );
        }

        final docs = snap.data!.docs.toList();
        docs.sort((a, b) {
          final aDate =
              (a.data()['createdAt'] as Timestamp?)?.toDate() ??
                  DateTime(2000);
          final bDate =
              (b.data()['createdAt'] as Timestamp?)?.toDate() ??
                  DateTime(2000);
          return bDate.compareTo(aDate);
        });

        if (docs.isEmpty) {
          return Card(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFE8E2F0)),
            ),
            child: const Padding(
              padding: EdgeInsets.all(15),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Color(0xFF7552B5),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No vaccination recommendations received yet.',
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: docs.map((doc) {
            return _OwnerRecommendationCard(
              recommendationId: doc.id,
              data: doc.data(),
            );
          }).toList(),
        );
      },
    );
  }
}

class _OwnerRecommendationCard extends StatefulWidget {
  final String recommendationId;
  final Map<String, dynamic> data;

  const _OwnerRecommendationCard({
    required this.recommendationId,
    required this.data,
  });

  @override
  State<_OwnerRecommendationCard> createState() =>
      _OwnerRecommendationCardState();
}

class _OwnerRecommendationCardState
    extends State<_OwnerRecommendationCard> {
  bool _saving = false;

  Future<void> _addToSchedule() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final data = widget.data;
      final dateValue = data['recommendedDate'];

      if (dateValue is! Timestamp) {
        throw Exception('Recommendation date is missing or invalid.');
      }

      final petId = '${data['petId'] ?? ''}';
      final petName = '${data['petName'] ?? 'Pet'}';
      final vaccine = '${data['vaccine'] ?? ''}';

      if (petId.isEmpty || vaccine.trim().isEmpty) {
        throw Exception('Pet or vaccine information is missing.');
      }

      final notes =
      'Recommended by veterinarian: ${data['notes'] ?? ''}'.trim();

      await VaccinationService.add(
        petId: petId,
        petName: petName,
        vaccine: vaccine,
        date: dateValue.toDate(),
        notes: notes,
      );

      await FirebaseFirestore.instance
          .collection('vaccinationRecommendations')
          .doc(widget.recommendationId)
          .update({
        'status': 'scheduled',
        'scheduledAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Added to your vaccination schedule.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add vaccine: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final vaccine = '${data['vaccine'] ?? 'Vaccine'}';
    final petName = '${data['petName'] ?? 'Pet'}';
    final vetName =
        '${data['veterinarianName'] ?? 'Your veterinarian'}';
    final notes = '${data['notes'] ?? ''}';
    final status = '${data['status'] ?? 'pending'}';

    final dateValue = data['recommendedDate'];
    final recommendedDate =
    dateValue is Timestamp ? dateValue.toDate() : null;
    final alreadyScheduled = status == 'scheduled';

    return Card(
      margin: const EdgeInsets.only(bottom: 11),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFFE8E2F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.vaccines_outlined,
                  color: Color(0xFF7552B5),
                  size: 26,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    vaccine,
                    style: const TextStyle(
                      color: pvInk,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  alreadyScheduled ? 'Scheduled' : 'New',
                  style: TextStyle(
                    color: alreadyScheduled
                        ? Colors.green
                        : const Color(0xFF7552B5),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text('Pet: $petName'),
            Text('Recommended by: $vetName'),
            if (recommendedDate != null)
              Text(
                'Recommended date: ${recommendedDate.day}/'
                    '${recommendedDate.month}/${recommendedDate.year}',
              ),
            if (notes.trim().isNotEmpty) ...[
              const SizedBox(height: 5),
              Text('Vet notes: $notes'),
            ],
            const SizedBox(height: 11),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: alreadyScheduled || _saving
                    ? null
                    : _addToSchedule,
                icon: _saving
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.calendar_month_rounded),
                label: Text(
                  alreadyScheduled
                      ? 'Added to Vaccination Schedule'
                      : 'Add to Vaccination Schedule',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7552B5),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerVaccinationPetCard extends StatelessWidget {
  final String petId;
  final Map<String, dynamic> petData;

  const _OwnerVaccinationPetCard({
    required this.petId,
    required this.petData,
  });

  @override
  Widget build(BuildContext context) {
    final petName = '${petData['name'] ?? 'Pet'}';
    final petType = '${petData['type'] ?? ''}';
    final breed = '${petData['breed'] ?? ''}';
    final details = [petType, breed]
        .where((value) => value.trim().isNotEmpty)
        .join(' • ');

    return Card(
      margin: const EdgeInsets.only(bottom: 13),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFFE8E2F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFF0EAF9),
                  child: Icon(
                    Icons.pets,
                    color: Color(0xFF7552B5),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        petName,
                        style: const TextStyle(
                          color: pvInk,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (details.isNotEmpty)
                        Text(
                          details,
                          style: const TextStyle(color: Colors.black54),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.vaccines_outlined),
                label: const Text('Vaccination Schedule'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VaccinationScheduleScreen(
                        petId: petId,
                      ),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF7552B5),
                  side: const BorderSide(color: Color(0xFFD9CDEA)),
                ),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.bar_chart_rounded),
                label: const Text('Vaccination Reports'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReportsScreen(
                        petId: petId,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7552B5),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
