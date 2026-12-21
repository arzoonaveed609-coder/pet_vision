import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:pet_vision/models/vet_info.dart';
import 'package:pet_vision/screens/pet_owner/my_request_screen.dart';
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
        builder: (_) => const MyRequestsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAFA),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (!widget.embedded)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back),
                ),
              ),

            // BRANDING + APPOINTMENTS AT TOP RIGHT
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.pets,
                        color: pvTeal,
                        size: 42,
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'PetVision',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          color: pvTeal,
                        ),
                      ),
                      const Text(
                        'Smart Care. Healthy Paws.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 14),

                if (!widget.embedded)
                  InkWell(
                    onTap: _openAppointments,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFCFE3E4),
                        ),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_month_outlined,
                            color: pvTeal,
                            size: 23,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Appointments',
                            style: TextStyle(
                              color: pvTeal,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 22),

            // MAP PREVIEW
            const _MapPreview(),

            const SizedBox(height: 22),

            const Center(
              child: Text(
                'Find a Vet by Location',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: pvInk,
                ),
              ),
            ),

            const SizedBox(height: 8),

            const Center(
              child: Text(
                'Search for nearby verified\nveterinarians',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: pvInk,
                ),
              ),
            ),

            const SizedBox(height: 22),

            // CURRENT LOCATION SEARCH
            PvButton(
              label: 'Find Vets Near Me',
              icon: Icons.location_on,
              color: pvTeal,
              busy: _locating,
              onPressed: _useLocation,
            ),

            const SizedBox(height: 14),

            Row(
              children: const [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('or'),
                ),
                Expanded(child: Divider()),
              ],
            ),

            const SizedBox(height: 14),

            // CITY / AREA SEARCH
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchCity(),
              decoration: InputDecoration(
                hintText: 'Search by City / Area',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(
                    Icons.arrow_forward,
                    color: pvTeal,
                  ),
                  onPressed: _searchCity,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: const BorderSide(
                    color: Color(0xFFCFE3E4),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// MAP PREVIEW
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

  // REFRESH LOCATION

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

  // SEARCH CITY / AREA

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

  // SORT FILTER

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

  // PREPARE VETERINARIAN DATA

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

  // BUILD

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4FAFA),
        centerTitle: true,
        title: const Text(
          'Nearby Veterinarians',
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
                    16, 4, 16, 24,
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

