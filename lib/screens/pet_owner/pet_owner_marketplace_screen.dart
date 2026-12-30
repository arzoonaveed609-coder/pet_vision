
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const _servicePurple = Color(0xFF7044D5);
const _serviceLavender = Color(0xFFF0EAFE);

// =====================================================
// BOOKING STATUS HELPERS
// =====================================================

String bookingStatusLabel(String status) {
  switch (status.toLowerCase().trim()) {
    case 'pending':
      return 'Pending';
    case 'accepted':
    case 'confirmed':
      return 'Accepted';
    case 'rejected':
      return 'Rejected';
    case 'completed':
      return 'Completed';
    default:
      return status;
  }
}

String _normalizedBookingStatus(dynamic value) {
  final status = (value ?? 'pending').toString().toLowerCase().trim();
  return status == 'confirmed' ? 'accepted' : status;
}

Color bookingStatusColor(String status) {
  switch (_normalizedBookingStatus(status)) {
    case 'pending':
      return Colors.orange;
    case 'accepted':
      return Colors.green;
    case 'rejected':
      return Colors.red;
    case 'completed':
      return Colors.blue;
    default:
      return Colors.grey;
  }
}

// =====================================================
// FIND EXISTING BOOKING
// Checks only the current owner's bookings.
// =====================================================

Future<QueryDocumentSnapshot<Map<String, dynamic>>?> _findExistingBooking(
    String ownerId,
    String serviceId,
    ) async {
  final snapshot = await FirebaseFirestore.instance
      .collection('serviceBookings')
      .where('ownerId', isEqualTo: ownerId)
      .get();

  final matching = snapshot.docs
      .where((doc) => doc.data()['serviceId'] == serviceId)
      .toList();

  if (matching.isEmpty) return null;

  matching.sort((a, b) {
    final aTime = a.data()['createdAt'];
    final bTime = b.data()['createdAt'];

    if (aTime is! Timestamp && bTime is! Timestamp) return 0;
    if (aTime is! Timestamp) return 1;
    if (bTime is! Timestamp) return -1;

    return bTime.compareTo(aTime);
  });

  return matching.first;
}

// =====================================================
// MAIN PET OWNER MARKETPLACE
// =====================================================

class PetOwnerMarketplaceScreen extends StatefulWidget {
  final int initialIndex;

  const PetOwnerMarketplaceScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<PetOwnerMarketplaceScreen> createState() =>
      _PetOwnerMarketplaceScreenState();
}

class _PetOwnerMarketplaceScreenState
    extends State<PetOwnerMarketplaceScreen> {
  String? _selectedSection;

  void _openSection(String section) {
    setState(() {
      _selectedSection = section;
    });
  }

  Future<bool> _handleBack() async {
    if (_selectedSection != null) {
      setState(() {
        _selectedSection = null;
      });
      return false;
    }

    return true;
  }

  @override
  Widget build(BuildContext context) {
    final title = _selectedSection == 'services'
        ? 'All Available Services'
        : _selectedSection == 'bookings'
        ? 'My Bookings'
        : 'Grooming & Boarding';

    return WillPopScope(
      onWillPop: _handleBack,
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF9FE),
        appBar: AppBar(
          backgroundColor: const Color(0xFFFAF9FE),
          elevation: 0,
          title: Text(title),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (_selectedSection != null) {
                setState(() {
                  _selectedSection = null;
                });
              } else {
                Navigator.of(context).maybePop();
              }
            },
          ),
        ),
        body: SafeArea(
          child: SizedBox.expand(
            child: _selectedSection == 'services'
                ? const _ServiceDirectory()
                : _selectedSection == 'bookings'
                ? const _MyBookingsScreen()
                : _buildMainMenu(),
          ),
        ),
      ),
    );
  }

  Widget _buildMainMenu() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF9677E5),
                _servicePurple,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              Icon(Icons.pets, color: Colors.white, size: 42),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Grooming & Boarding',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Find pet-care services and manage your bookings.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Explore',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 13),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SizedBox(
                height: 205,
                child: _MarketplaceMenuCard(
                  icon: Icons.storefront_outlined,
                  title: 'All Services',
                  subtitle: 'Explore grooming and boarding services.',
                  onTap: () => _openSection('services'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 205,
                child: _MarketplaceMenuCard(
                  icon: Icons.calendar_month_outlined,
                  title: 'My Bookings',
                  subtitle:
                  'View Pending, Accepted, Rejected and Completed bookings.',
                  onTap: () => _openSection('bookings'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// =====================================================
// MAIN MENU BOX
// =====================================================

class _MarketplaceMenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MarketplaceMenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(
          color: _servicePurple.withValues(alpha: 0.18),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.expand(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 16,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  height: 55,
                  width: 55,
                  decoration: const BoxDecoration(
                    color: _serviceLavender,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: _servicePurple,
                    size: 29,
                  ),
                ),
                const SizedBox(height: 13),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Center(
                    child: Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward,
                  color: _servicePurple,
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================
// ALL AVAILABLE SERVICES
// BOARDING & GROOMING GROUPS
// =====================================================

// =====================================================
// ALL AVAILABLE SERVICES
// BOARDING & GROOMING GROUPS
// =====================================================

class _ServiceDirectory extends StatefulWidget {
  const _ServiceDirectory();

  @override
  State<_ServiceDirectory> createState() => _ServiceDirectoryState();
}

class _ServiceDirectoryState extends State<_ServiceDirectory> {
  String? _selectedCategory;

  void _openCategory(String category) {
    setState(() {
      _selectedCategory = category;
    });
  }

  void _backToCategories() {
    setState(() {
      _selectedCategory = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('providerServices')
          .where('role', isEqualTo: 'service_provider')
          .where('verificationStatus', isEqualTo: 'approved')
          .where('available', isEqualTo: true)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Could not load Grooming & Boarding services.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final allServices = snap.data!.docs.where((doc) {
          final data = doc.data();
          final type = '${data['type'] ?? ''}'.toLowerCase().trim();

          final isApproved = data['verificationStatus'] == 'approved';
          final isAvailable = data['available'] == true;
          final isCorrectRole = data['role'] == 'service_provider';

          final isValidCategory =
              type.contains('groom') || type.contains('board');

          return isApproved &&
              isAvailable &&
              isCorrectRole &&
              isValidCategory;
        }).toList();

        allServices.sort((a, b) {
          final aTime = a.data()['createdAt'];
          final bTime = b.data()['createdAt'];

          if (aTime is! Timestamp && bTime is! Timestamp) {
            return 0;
          }

          if (aTime is! Timestamp) return 1;
          if (bTime is! Timestamp) return -1;

          return bTime.compareTo(aTime);
        });

        final boardingServices = allServices.where((doc) {
          final type = '${doc.data()['type'] ?? ''}'.toLowerCase();
          return type.contains('board');
        }).toList();

        final groomingServices = allServices.where((doc) {
          final type = '${doc.data()['type'] ?? ''}'.toLowerCase();
          return type.contains('groom');
        }).toList();

        final selectedServices = _selectedCategory == 'boarding'
            ? boardingServices
            : _selectedCategory == 'grooming'
            ? groomingServices
            : <QueryDocumentSnapshot<Map<String, dynamic>>>[];

        return RefreshIndicator(
          onRefresh: () async {
            await FirebaseFirestore.instance
                .collection('providerServices')
                .get();
          },
          child: _selectedCategory == null
              ? _buildCategoryMenu(
            boardingCount: boardingServices.length,
            groomingCount: groomingServices.length,
          )
              : _buildCategoryServices(
            services: selectedServices,
          ),
        );
      },
    );
  }

  Widget _buildCategoryMenu({
    required int boardingCount,
    required int groomingCount,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Choose Service Category',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Select Boarding or Grooming to explore available services.',
          style: TextStyle(
            color: Colors.grey,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SizedBox(
                height: 190,
                child: _MarketplaceMenuCard(
                  icon: Icons.hotel_outlined,
                  title: 'Boarding',
                  subtitle: '$boardingCount available services',
                  onTap: () => _openCategory('boarding'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 190,
                child: _MarketplaceMenuCard(
                  icon: Icons.content_cut,
                  title: 'Grooming',
                  subtitle: '$groomingCount available services',
                  onTap: () => _openCategory('grooming'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCategoryServices({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> services,
  }) {
    final categoryTitle = _selectedCategory == 'boarding'
        ? 'Boarding Services'
        : 'Grooming Services';

    return Column(
      children: [
        // Category heading - second back arrow removed.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  categoryTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${services.length} services',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        Expanded(
          child: services.isEmpty
              ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _selectedCategory == 'boarding'
                        ? Icons.hotel_outlined
                        : Icons.content_cut,
                    size: 55,
                    color: _servicePurple,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No $categoryTitle available yet.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Please check again later.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
              : ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: services.length,
            itemBuilder: (context, index) {
              final doc = services[index];

              return _MarketplaceServiceCard(
                serviceId: doc.id,
                service: doc.data(),
              );
            },
          ),
        ),
      ],
    );
  }
}

// =====================================================
// MARKETPLACE SERVICE CARD
// =====================================================

class _MarketplaceServiceCard extends StatelessWidget {
  final String serviceId;
  final Map<String, dynamic> service;

  const _MarketplaceServiceCard({
    required this.serviceId,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final type = '${service['type'] ?? 'Service'}';
    final boarding = type.toLowerCase().contains('board');
    final imageUrl = '${service['imageUrl'] ?? ''}'.trim();

    final location = [
      service['address'],
      service['city'],
    ]
        .where((value) =>
    value != null && value.toString().trim().isNotEmpty)
        .map((value) => value.toString().trim())
        .join(', ');

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ServiceProviderDetailScreen(
                serviceId: serviceId,
                service: service,
              ),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ServiceImage(imageUrl: imageUrl, height: 175),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${service['name'] ?? 'Pet Care Service'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      Icon(
                        boarding
                            ? Icons.hotel_outlined
                            : Icons.content_cut,
                        color: _servicePurple,
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '$type • Rs. ${service['charge'] ?? 'Ask provider'}',
                    style: const TextStyle(
                      color: _servicePurple,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${service['description'] ?? 'Professional pet care'}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 19,
                        color: _servicePurple,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          location.isEmpty
                              ? 'Location not provided'
                              : location,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _ServiceRating(serviceId: serviceId),
                  const SizedBox(height: 8),
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'View Details  ›',
                      style: TextStyle(
                        color: _servicePurple,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// SERVICE IMAGE
// =====================================================

class _ServiceImage extends StatelessWidget {
  final String imageUrl;
  final double height;

  const _ServiceImage({
    required this.imageUrl,
    this.height = 175,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return _placeholder();
    }

    return Image.network(
      imageUrl,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;

        return Container(
          height: height,
          color: _serviceLavender,
          alignment: Alignment.center,
          child: const CircularProgressIndicator(),
        );
      },
      errorBuilder: (context, error, stackTrace) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      height: height,
      width: double.infinity,
      color: _serviceLavender,
      alignment: Alignment.center,
      child: const Icon(
        Icons.storefront_outlined,
        size: 48,
        color: _servicePurple,
      ),
    );
  }
}

// =====================================================
// STATUS PILL
// =====================================================

class _BookingStatusPill extends StatelessWidget {
  final String status;

  const _BookingStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final normalized = _normalizedBookingStatus(status);
    final color = bookingStatusColor(normalized);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
        ),
      ),
      child: Text(
        bookingStatusLabel(normalized),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// =====================================================
// SERVICE RATING
// =====================================================

class _ServiceRating extends StatelessWidget {
  final String serviceId;

  const _ServiceRating({required this.serviceId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('serviceReviews')
          .where('serviceId', isEqualTo: serviceId)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return const SizedBox.shrink();

        if (!snap.hasData) {
          return const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          );
        }

        double total = 0;
        int count = 0;

        for (final review in snap.data!.docs) {
          final rating = review.data()['rating'];

          if (rating is num && rating >= 1 && rating <= 5) {
            total += rating.toDouble();
            count++;
          }
        }

        final average = count == 0 ? 0.0 : total / count;

        return Row(
          children: [
            const Icon(Icons.star, color: Colors.amber, size: 19),
            const SizedBox(width: 5),
            Text(
              count == 0
                  ? 'No reviews yet'
                  : '${average.toStringAsFixed(1)} ($count reviews)',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        );
      },
    );
  }
}

// =====================================================
// MY BOOKINGS SCREEN
// =====================================================

class _MyBookingsScreen extends StatefulWidget {
  const _MyBookingsScreen();

  @override
  State<_MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<_MyBookingsScreen> {
  String _filter = 'all';

  final List<Map<String, String>> _filters = const [
    {'key': 'all', 'label': 'All'},
    {'key': 'pending', 'label': 'Pending'},
    {'key': 'accepted', 'label': 'Accepted'},
    {'key': 'rejected', 'label': 'Rejected'},
    {'key': 'completed', 'label': 'Completed'},
  ];

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Please sign in to view your bookings.'),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('serviceBookings')
          .where('ownerId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Unable to load your bookings. Please check your connection or permissions.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final bookings = snap.data!.docs.toList();

        bookings.sort((a, b) {
          final aTime = a.data()['createdAt'];
          final bTime = b.data()['createdAt'];

          if (aTime is! Timestamp && bTime is! Timestamp) return 0;
          if (aTime is! Timestamp) return 1;
          if (bTime is! Timestamp) return -1;

          return bTime.compareTo(aTime);
        });

        final filtered = bookings.where((doc) {
          if (_filter == 'all') return true;

          final status = _normalizedBookingStatus(
            doc.data()['status'],
          );

          return status == _filter;
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((filter) {
                    final selected = _filter == filter['key'];

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter['label']!),
                        selected: selected,
                        selectedColor: _serviceLavender,
                        labelStyle: TextStyle(
                          color: selected
                              ? _servicePurple
                              : Colors.black87,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                        side: BorderSide(
                          color: selected
                              ? _servicePurple
                              : Colors.grey.shade300,
                        ),
                        onSelected: (_) {
                          setState(() {
                            _filter = filter['key']!;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 5,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${filtered.length} booking${filtered.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? _emptyBookings()
                  : ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final doc = filtered[index];

                  return _MyBookingCard(
                    bookingId: doc.id,
                    booking: doc.data(),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _emptyBookings() {
    final message = _filter == 'all'
        ? 'You have not booked any services yet.'
        : 'No ${bookingStatusLabel(_filter).toLowerCase()} bookings found.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              size: 55,
              color: _servicePurple,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// MY BOOKING CARD
// Review button appears only after completion.
// =====================================================

class _MyBookingCard extends StatelessWidget {
  final String bookingId;
  final Map<String, dynamic> booking;

  const _MyBookingCard({
    required this.bookingId,
    required this.booking,
  });

  @override
  Widget build(BuildContext context) {
    final status = _normalizedBookingStatus(booking['status']);
    final reviewSubmitted = booking['reviewSubmitted'] == true;

    final scheduledAt = booking['scheduledAt'] is Timestamp
        ? (booking['scheduledAt'] as Timestamp).toDate()
        : null;

    final dateText = scheduledAt == null
        ? 'Date not available'
        : '${scheduledAt.day}/${scheduledAt.month}/${scheduledAt.year}';

    return Card(
      margin: const EdgeInsets.only(bottom: 13),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: _serviceLavender,
                  child: Icon(
                    Icons.storefront_outlined,
                    color: _servicePurple,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    '${booking['serviceName'] ?? 'Pet Service'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                _BookingStatusPill(status: status),
              ],
            ),
            const SizedBox(height: 13),
            _SmallBookingInfo(
              icon: Icons.category_outlined,
              text: '${booking['serviceType'] ?? 'Service'}',
            ),
            _SmallBookingInfo(
              icon: Icons.pets,
              text: '${booking['petName'] ?? 'Pet'}',
            ),
            _SmallBookingInfo(
              icon: Icons.calendar_month,
              text: dateText,
            ),
            _SmallBookingInfo(
              icon: Icons.access_time,
              text: '${booking['timeSlot'] ?? 'Time not available'}',
            ),
            _SmallBookingInfo(
              icon: Icons.payments_outlined,
              text: 'Rs. ${booking['charge'] ?? 'N/A'}',
            ),

            // REVIEW BUTTON
            if (status == 'completed') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: reviewSubmitted
                    ? OutlinedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.check_circle),
                  label: const Text('Review Submitted'),
                )
                    : ElevatedButton.icon(
                  onPressed: () {
                    _showBookingReviewDialog(
                      context,
                      bookingId: bookingId,
                      booking: booking,
                    );
                  },
                  icon: const Icon(Icons.star_outline),
                  label: const Text('Write a Review'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _servicePurple,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],

            const Divider(height: 22),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ServiceBookingStatusScreen(
                        bookingId: bookingId,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('View Booking Details'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// PET OWNER REVIEW FORM
// Only completed bookings can be reviewed.
// One review per booking.
// =====================================================

Future<void> _showBookingReviewDialog(
    BuildContext context, {
      required String bookingId,
      required Map<String, dynamic> booking,
    }) async {
  int selectedRating = 5;
  final reviewController = TextEditingController();

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      bool submitting = false;

      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Text('Write a Review'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${booking['serviceName'] ?? 'Pet Service'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Rate your experience',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starNumber = index + 1;

                      return IconButton(
                        onPressed: submitting
                            ? null
                            : () {
                          setDialogState(() {
                            selectedRating = starNumber;
                          });
                        },
                        icon: Icon(
                          starNumber <= selectedRating
                              ? Icons.star
                              : Icons.star_border,
                          color: Colors.amber,
                          size: 32,
                        ),
                      );
                    }),
                  ),
                  Center(
                    child: Text(
                      '$selectedRating out of 5 stars',
                      style: const TextStyle(
                        color: _servicePurple,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: reviewController,
                    maxLines: 4,
                    maxLength: 500,
                    enabled: !submitting,
                    decoration: InputDecoration(
                      hintText: 'Share your experience...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: submitting
                    ? null
                    : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: submitting
                    ? null
                    : () async {
                  final reviewText = reviewController.text.trim();

                  if (reviewText.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please write your feedback.',
                        ),
                      ),
                    );
                    return;
                  }

                  setDialogState(() {
                    submitting = true;
                  });

                  try {
                    await _submitBookingReview(
                      bookingId: bookingId,
                      rating: selectedRating,
                      reviewText: reviewText,
                    );

                    if (!dialogContext.mounted) return;

                    Navigator.pop(dialogContext);

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Your review has been submitted successfully.',
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } catch (e) {
                    if (!dialogContext.mounted) return;

                    setDialogState(() {
                      submitting = false;
                    });

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Review failed: ${e.toString().replaceFirst('Exception: ', '')}',
                        ),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _servicePurple,
                  foregroundColor: Colors.white,
                ),
                child: submitting
                    ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text('Submit Review'),
              ),
            ],
          );
        },
      );
    },
  );

  reviewController.dispose();
}

// =====================================================
// SAVE REVIEW USING FIRESTORE TRANSACTION
// =====================================================

Future<void> _submitBookingReview({
  required String bookingId,
  required int rating,
  required String reviewText,
}) async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    throw Exception('Please sign in first.');
  }

  if (rating < 1 || rating > 5) {
    throw Exception('Please select a valid rating.');
  }

  final cleanReview = reviewText.trim();

  if (cleanReview.isEmpty || cleanReview.length > 500) {
    throw Exception('Review must contain 1 to 500 characters.');
  }

  final firestore = FirebaseFirestore.instance;

  final bookingRef = firestore
      .collection('serviceBookings')
      .doc(bookingId);

  // Deterministic ID prevents multiple reviews for one booking.
  final reviewRef = firestore
      .collection('serviceReviews')
      .doc(bookingId);

  await firestore.runTransaction((transaction) async {
    final bookingSnapshot = await transaction.get(bookingRef);
    final reviewSnapshot = await transaction.get(reviewRef);

    if (!bookingSnapshot.exists) {
      throw Exception('Booking not found.');
    }

    final bookingData = bookingSnapshot.data()!;

    if (bookingData['ownerId'] != user.uid) {
      throw Exception(
        'You cannot review another owner\'s booking.',
      );
    }

    final status = _normalizedBookingStatus(
      bookingData['status'],
    );

    if (status != 'completed') {
      throw Exception(
        'You can submit a review only after the booking is completed.',
      );
    }

    if (bookingData['reviewSubmitted'] == true ||
        reviewSnapshot.exists) {
      throw Exception(
        'You have already reviewed this booking.',
      );
    }

    final providerId =
    '${bookingData['providerId'] ?? ''}'.trim();

    final serviceId =
    '${bookingData['serviceId'] ?? ''}'.trim();

    if (providerId.isEmpty || serviceId.isEmpty) {
      throw Exception(
        'Booking provider or service information is missing.',
      );
    }

    transaction.set(reviewRef, {
      'ownerId': user.uid,
      'ownerName': bookingData['ownerName'] ??
          user.displayName ??
          'Pet Owner',
      'bookingId': bookingId,
      'providerId': providerId,
      'serviceId': serviceId,
      'serviceName': bookingData['serviceName'] ?? 'Pet Service',
      'rating': rating,
      'review': cleanReview,
      'createdAt': FieldValue.serverTimestamp(),
    });

    transaction.update(bookingRef, {
      'reviewSubmitted': true,
      'reviewSubmittedAt': FieldValue.serverTimestamp(),
    });
  });
}

// =====================================================
// SMALL BOOKING INFO
// =====================================================

class _SmallBookingInfo extends StatelessWidget {
  final IconData icon;
  final String text;

  const _SmallBookingInfo({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 17, color: _servicePurple),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// SERVICE PROVIDER DETAIL
// =====================================================

class ServiceProviderDetailScreen extends StatelessWidget {
  final String serviceId;
  final Map<String, dynamic> service;

  const ServiceProviderDetailScreen({
    super.key,
    required this.serviceId,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final location = [
      service['address'],
      service['city'],
    ]
        .where((value) =>
    value != null && value.toString().trim().isNotEmpty)
        .map((value) => value.toString().trim())
        .join(', ');

    return Scaffold(
      appBar: AppBar(title: const Text('Provider Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _ServiceImage(
            imageUrl: '${service['imageUrl'] ?? ''}'.trim(),
            height: 190,
          ),
          const SizedBox(height: 18),
          Text(
            '${service['name'] ?? 'Pet Care Provider'}',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            '${service['type'] ?? 'Pet service'}',
            style: const TextStyle(
              color: _servicePurple,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${service['description'] ?? 'Service details are provided by the registered provider.'}',
          ),
          const SizedBox(height: 14),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.payments_outlined,
              color: _servicePurple,
            ),
            title: Text('Rs. ${service['charge'] ?? 'Price on request'}'),
            subtitle: const Text('Service charge'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.location_on_outlined,
              color: _servicePurple,
            ),
            title: Text(
              location.isEmpty ? 'Location not provided' : location,
            ),
            subtitle: const Text('Service location'),
          ),
          const Divider(height: 28),
          _ServiceReviews(serviceId: serviceId),
          const SizedBox(height: 22),
          _ServiceDetailBookingAction(
            serviceId: serviceId,
            service: service,
          ),
        ],
      ),
    );
  }
}

// =====================================================
// DETAIL SCREEN BOOKING ACTION
// =====================================================

class _ServiceDetailBookingAction extends StatelessWidget {
  final String serviceId;
  final Map<String, dynamic> service;

  const _ServiceDetailBookingAction({
    required this.serviceId,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Text('Please sign in to book a service.');
    }

    return SizedBox(
      height: 50,
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ServiceBookingScreen(
                serviceId: serviceId,
                service: service,
              ),
            ),
          );
        },
        icon: const Icon(Icons.calendar_month),
        label: const Text('Book Appointment'),
      ),
    );
  }
}

// =====================================================
// CUSTOMER REVIEWS
// =====================================================

class _ServiceReviews extends StatelessWidget {
  final String serviceId;

  const _ServiceReviews({required this.serviceId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('serviceReviews')
          .where('serviceId', isEqualTo: serviceId)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return const SizedBox.shrink();

        if (!snap.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final reviews = snap.data!.docs;

        double total = 0;
        int count = 0;

        for (final review in reviews) {
          final rating = review.data()['rating'];

          if (rating is num && rating >= 1 && rating <= 5) {
            total += rating.toDouble();
            count++;
          }
        }

        final average = count == 0 ? 0.0 : total / count;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 25),
                const SizedBox(width: 6),
                Text(
                  count == 0
                      ? 'No reviews yet'
                      : '${average.toStringAsFixed(1)} ($count reviews)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Customer Reviews',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            if (reviews.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No customer reviews yet.'),
              )
            else
              ...reviews.map((review) {
                final data = review.data();
                final rating = data['rating'];
                final stars = rating is num
                    ? rating.toInt().clamp(0, 5)
                    : 0;
                final reviewText = '${data['review'] ?? ''}'.trim();

                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: _serviceLavender,
                      child: Icon(
                        Icons.person_outline,
                        color: _servicePurple,
                      ),
                    ),
                    title: Row(
                      children: List.generate(
                        5,
                            (index) => Icon(
                          index < stars ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 19,
                        ),
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        reviewText.isEmpty
                            ? 'No written comment.'
                            : reviewText,
                      ),
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

// =====================================================
// SERVICE BOOKING SCREEN
// =====================================================

class ServiceBookingScreen extends StatefulWidget {
  final String serviceId;
  final Map<String, dynamic> service;

  const ServiceBookingScreen({
    super.key,
    required this.serviceId,
    required this.service,
  });

  @override
  State<ServiceBookingScreen> createState() =>
      _ServiceBookingScreenState();
}

class _ServiceBookingScreenState extends State<ServiceBookingScreen> {
  String? _petId;

  DateTime _date = DateTime.now().add(const Duration(days: 1));

  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);

  final _notes = TextEditingController();

  bool _saving = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in first.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Book Appointment')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('pets')
            .where('ownerId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Unable to load pets.'));
          }

          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final pets = snap.data!.docs;

          if (pets.isEmpty) {
            return const Center(
              child: Text('Please add a pet profile before booking.'),
            );
          }

          if (_petId == null || !pets.any((pet) => pet.id == _petId)) {
            _petId = pets.first.id;
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${widget.service['name'] ?? 'Pet Service'}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 18),
              const Text(
                'Select Pet',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _petId,
                items: pets.map((pet) {
                  return DropdownMenuItem<String>(
                    value: pet.id,
                    child: Text(
                      '${pet.data()['name'] ?? 'Pet'} (${pet.data()['type'] ?? ''})',
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _petId = value);
                },
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.pets),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Select Date',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.calendar_month,
                  color: _servicePurple,
                ),
                title: Text('${_date.day}/${_date.month}/${_date.year}'),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(
                      const Duration(days: 365),
                    ),
                  );

                  if (date != null && mounted) {
                    setState(() => _date = date);
                  }
                },
              ),
              const Text(
                'Select Time',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.access_time,
                  color: _servicePurple,
                ),
                title: Text(_time.format(context)),
                trailing: const Icon(Icons.schedule),
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: _time,
                  );

                  if (time != null && mounted) {
                    setState(() => _time = time);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notes,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Additional Notes (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _saving
                      ? null
                      : () {
                    final selectedPet = pets.firstWhere(
                          (pet) => pet.id == _petId,
                    );

                    _submit(selectedPet.data());
                  },
                  child: _saving
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text('Check Availability & Book'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ===================================================
  // VERIFY SERVICE AND SUBMIT BOOKING
  // ===================================================

  Future<void> _submit(Map<String, dynamic> pet) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || _petId == null || _saving) return;

    setState(() => _saving = true);

    try {
      final providerId = '${widget.service['providerId'] ?? ''}'.trim();

      if (providerId.isEmpty || providerId == user.uid) {
        throw Exception('Invalid service provider.');
      }

      final existingBooking = await _findExistingBooking(
        user.uid,
        widget.serviceId,
      );

      if (existingBooking != null) {
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ServiceBookingStatusScreen(
              bookingId: existingBooking.id,
            ),
          ),
        );
        return;
      }

      final serviceSnapshot = await FirebaseFirestore.instance
          .collection('providerServices')
          .doc(widget.serviceId)
          .get();

      if (!serviceSnapshot.exists) {
        throw Exception('This service is no longer available.');
      }

      final latestService = serviceSnapshot.data()!;

      if (latestService['role'] != 'service_provider' ||
          latestService['verificationStatus'] != 'approved' ||
          latestService['available'] != true ||
          '${latestService['providerId'] ?? ''}' != providerId) {
        throw Exception(
          'This service is currently unavailable. Please select another service.',
        );
      }

      final date = DateTime(
        _date.year,
        _date.month,
        _date.day,
        _time.hour,
        _time.minute,
      );

      if (date.isBefore(DateTime.now())) {
        throw Exception('Please select a future date and time.');
      }

      final booking = await FirebaseFirestore.instance
          .collection('serviceBookings')
          .add({
        'ownerId': user.uid,
        'ownerName': user.displayName ?? user.email ?? 'Pet Owner',
        'providerId': providerId,
        'serviceId': widget.serviceId,
        'serviceName': latestService['name'] ?? 'Pet service',
        'serviceType': latestService['type'] ?? 'Grooming',
        'petId': _petId,
        'petName': pet['name'] ?? 'Pet',
        'petType': pet['type'] ?? '',
        'charge': latestService['charge'],
        'scheduledAt': Timestamp.fromDate(date),
        'timeSlot': _time.format(context),
        'notes': _notes.text.trim(),

        // Initial booking status
        'status': 'pending',

        // Review has not been submitted yet
        'reviewSubmitted': false,

        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ServiceBookingStatusScreen(
            bookingId: booking.id,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Booking failed: ${e.toString().replaceFirst('Exception: ', '')}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}

// =====================================================
// BOOKING STATUS - LIVE FIRESTORE UPDATES
// =====================================================

class ServiceBookingStatusScreen extends StatelessWidget {
  final String bookingId;

  const ServiceBookingStatusScreen({
    super.key,
    required this.bookingId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Booking Status')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('serviceBookings')
            .doc(bookingId)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Text('Unable to load booking status.'),
            );
          }

          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snap.data!.exists) {
            return const Center(child: Text('Booking not found.'));
          }

          final booking = snap.data!.data()!;
          final status = _normalizedBookingStatus(booking['status']);

          final accepted = status == 'accepted';
          final rejected = status == 'rejected';
          final completed = status == 'completed';

          final date = booking['scheduledAt'] is Timestamp
              ? (booking['scheduledAt'] as Timestamp).toDate()
              : null;

          final statusColor = bookingStatusColor(status);

          final statusIcon = completed
              ? Icons.task_alt
              : accepted
              ? Icons.check_circle
              : rejected
              ? Icons.cancel
              : Icons.hourglass_top;

          final statusMessage = completed
              ? 'Your appointment has been completed.'
              : accepted
              ? 'Your appointment has been accepted by the provider.'
              : rejected
              ? 'Your booking request was rejected by the provider.'
              : 'Your booking request has been sent to the provider. Please wait for confirmation.';

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Icon(statusIcon, color: statusColor, size: 90),
                const SizedBox(height: 20),
                Text(
                  completed
                      ? 'Booking Completed'
                      : accepted
                      ? 'Booking Accepted'
                      : rejected
                      ? 'Booking Rejected'
                      : 'Booking Pending',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(statusMessage, textAlign: TextAlign.center),
                const SizedBox(height: 18),
                _BookingStatusPill(status: status),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _BookingDetailRow(
                          icon: Icons.storefront_outlined,
                          title: 'Service',
                          value: '${booking['serviceName'] ?? 'Service'}',
                        ),
                        const Divider(),
                        _BookingDetailRow(
                          icon: Icons.pets,
                          title: 'Pet',
                          value: '${booking['petName'] ?? 'Pet'}',
                        ),
                        const Divider(),
                        _BookingDetailRow(
                          icon: Icons.category_outlined,
                          title: 'Service Type',
                          value: '${booking['serviceType'] ?? 'N/A'}',
                        ),
                        const Divider(),
                        _BookingDetailRow(
                          icon: Icons.calendar_month,
                          title: 'Date',
                          value: date == null
                              ? 'Not available'
                              : '${date.day}/${date.month}/${date.year}',
                        ),
                        const Divider(),
                        _BookingDetailRow(
                          icon: Icons.access_time,
                          title: 'Time',
                          value: '${booking['timeSlot'] ?? 'Not available'}',
                        ),
                        const Divider(),
                        _BookingDetailRow(
                          icon: Icons.payments_outlined,
                          title: 'Charge',
                          value: 'Rs. ${booking['charge'] ?? 'N/A'}',
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// =====================================================
// BOOKING DETAIL ROW
// =====================================================

class _BookingDetailRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _BookingDetailRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, color: _servicePurple, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
