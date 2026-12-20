import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/models/vet_info.dart';
import 'package:pet_vision/screens/pet_owner/my_request_screen.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/vet_finder/vet_profile_screen.dart';
import 'package:pet_vision/services/location_service.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

/// Screen 1 of the design: "Find a Vet" (Use My Location / Search by City / Area).
class FindVetScreen extends StatefulWidget {
  /// When embedded inside another page (tab) the back arrow and bottom bar are hidden.
  final bool embedded;
  const FindVetScreen({super.key, this.embedded = false});
  @override
  State<FindVetScreen> createState() => _FindVetScreenState();
}

class _FindVetScreenState extends State<FindVetScreen> {
  final _search = TextEditingController();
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
        MaterialPageRoute(builder: (_) => NearbyVetsScreen(lat: loc.lat, lng: loc.lng, label: loc.label)),
      );
    } on LocationException catch (e) {
      pvSnack(context, e.message);
    } catch (e) {
      pvSnack(context, 'Could not get your location: $e');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _searchCity() {
    final q = _search.text.trim();
    if (q.isEmpty) {
      pvSnack(context, 'Enter a city or area to search.');
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => NearbyVetsScreen(label: q, query: q)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF4FAFA),
    bottomNavigationBar: widget.embedded
        ? null
        : PvBottomBar(accent: pvTeal, selected: 0, items: [
      const PvBarItem('Home', Icons.home_outlined, 0),
      const PvBarItem('My Pets', Icons.pets_outlined, 1),
      PvBarItem('Appointments', Icons.calendar_month_outlined, -1,
          onTap: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const MyRequestsScreen()))),
      const PvBarItem('Profile', Icons.person_outline, 4),
    ]),
    body: SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
        if (!widget.embedded)
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back)),
          ),
        const Center(child: Icon(Icons.pets, color: pvTeal, size: 46)),
        const Center(
            child: Text('PetVision',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: pvTeal))),
        const Center(child: Text('Smart Care. Healthy Paws.', style: TextStyle(fontSize: 12))),
        const SizedBox(height: 18),
        const _MapPreview(),
        const SizedBox(height: 22),
        const Center(
            child: Text('Find a Vet', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: pvInk))),
        const SizedBox(height: 8),
        const Center(
            child: Text('Search for nearby verified\nveterinarians',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: pvInk))),
        const SizedBox(height: 22),
        PvButton(
            label: 'Use My Location',
            icon: Icons.near_me,
            color: pvTeal,
            busy: _locating,
            onPressed: _useLocation),
        const SizedBox(height: 14),
        Row(children: const [
          Expanded(child: Divider()),
          Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('or')),
          Expanded(child: Divider()),
        ]),
        const SizedBox(height: 14),
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _searchCity(),
          decoration: InputDecoration(
            hintText: 'Search by City / Area',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward, color: pvTeal), onPressed: _searchCity),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Color(0xFFCFE3E4))),
          ),
        ),
      ]),
    ),
  );
}

class _MapPreview extends StatelessWidget {
  const _MapPreview();
  @override
  Widget build(BuildContext context) => Container(
    height: 150,
    decoration: BoxDecoration(
      color: const Color(0xFFDCEFF0),
      borderRadius: BorderRadius.circular(18),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(alignment: Alignment.center, children: [
      Positioned.fill(child: CustomPaint(painter: _RoadsPainter())),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: const BoxDecoration(color: pvTeal, shape: BoxShape.circle),
        child: const Icon(Icons.pets, color: Colors.white, size: 30),
      ),
    ]),
  );
}

class _RoadsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = Colors.white.withOpacity(.85)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, s.height * .3), Offset(s.width, s.height * .55), p);
    canvas.drawLine(Offset(s.width * .25, 0), Offset(s.width * .4, s.height), p);
    canvas.drawLine(Offset(s.width * .75, 0), Offset(s.width * .6, s.height), p);
    canvas.drawLine(Offset(0, s.height * .85), Offset(s.width, s.height * .8), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Screen 3 of the design: "Nearby Veterinarians".
class NearbyVetsScreen extends StatefulWidget {
  final double? lat, lng;
  final String label;
  final String? query;
  const NearbyVetsScreen({super.key, this.lat, this.lng, required this.label, this.query});
  @override
  State<NearbyVetsScreen> createState() => _NearbyVetsScreenState();
}

class _NearbyVetsScreenState extends State<NearbyVetsScreen> {
  late final TextEditingController _loc = TextEditingController(text: widget.label);
  double? _lat, _lng;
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
      pvSnack(context, e.message);
    } catch (e) {
      pvSnack(context, 'Could not refresh location: $e');
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _typedSearch(String v) {
    final q = v.trim();
    if (q.isEmpty) return;
    setState(() {
      _lat = null;
      _lng = null;
      _query = q;
      _sort = 'rating';
    });
  }

  void _openFilter() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Sort by', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)))),
          for (final o in const [['distance', 'Nearest first'], ['rating', 'Highest rated']])
            ListTile(
              leading: Icon(_sort == o[0] ? Icons.radio_button_checked : Icons.radio_button_off, color: pvTeal),
              title: Text(o[1]),
              onTap: () {
                setState(() => _sort = o[0]);
                Navigator.pop(ctx);
              },
            ),
        ]),
      ),
    );
  }

  List<VetInfo> _prepare(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    var vets = docs.map(VetInfo.fromDoc).toList();
    for (final v in vets) {
      if (_lat != null && _lng != null && v.lat != null && v.lng != null) {
        v.distanceKm = LocationService.distanceKm(_lat!, _lng!, v.lat!, v.lng!);
      }
    }
    final q = _query?.toLowerCase();
    if (q != null && q.isNotEmpty) {
      final terms = q.split(RegExp(r'[,\s]+')).where((t) => t.isNotEmpty).toList();
      vets = vets.where((v) {
        final hay = '${v.city} ${v.clinic} ${v.name}'.toLowerCase();
        return terms.any(hay.contains);
      }).toList();
    }
    if (_sort == 'rating') {
      vets.sort((a, b) => (b.rating ?? -1).compareTo(a.rating ?? -1));
    } else {
      vets.sort((a, b) => (a.distanceKm ?? 1e9).compareTo(b.distanceKm ?? 1e9));
    }
    return vets;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF4FAFA),
    appBar: AppBar(
      backgroundColor: const Color(0xFFF4FAFA),
      centerTitle: true,
      title: const Text('Nearby Veterinarians', style: TextStyle(fontWeight: FontWeight.w700)),
      actions: [IconButton(tooltip: 'Sort', icon: const Icon(Icons.filter_list), onPressed: _openFilter)],
    ),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: TextField(
          controller: _loc,
          textInputAction: TextInputAction.search,
          onSubmitted: _typedSearch,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.location_on, color: pvTeal),
            suffixIcon: _refreshing
                ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                : IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
          ),
        ),
      ),
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('providerServices')
              .where('role', isEqualTo: 'veterinarian')
              .where('verificationStatus', isEqualTo: 'approved')
              .where('available', isEqualTo: true)
              .snapshots(),
          builder: (context, snap) {
            if (snap.hasError) return Center(child: Text('Could not load veterinarians: ${snap.error}'));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: pvTeal));
            final vets = _prepare(snap.data!.docs);
            if (vets.isEmpty) {
              return const Center(
                  child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No verified veterinarians found for this location.',
                          textAlign: TextAlign.center)));
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: vets.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _VetCard(vet: vets[i]),
            );
          },
        ),
      ),
    ]),
  );
}

class _VetCard extends StatelessWidget {
  final VetInfo vet;

  const _VetCard({required this.vet});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFDCEBEC)),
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
                  errorBuilder: (_, __, ___) => Container(
                    color: pvTealSoft,
                    child: const Icon(
                      Icons.person,
                      color: pvTeal,
                      size: 40,
                    ),
                  ),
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
                style: const TextStyle(color: Colors.black54),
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
                        builder: (_) => VetProfileScreen(vet: vet),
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
