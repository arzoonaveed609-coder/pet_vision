
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';

import 'package:pet_vision/screens/shared/role_widgets.dart';
import 'package:pet_vision/cloudinary_service.dart';

const Color _providerPurple = Color(0xFF7044D5);
const Color _providerBackground = Color(0xFFFAF9FE);

// =====================================================
// SERVICE PROVIDER DASHBOARD
// =====================================================

class ServiceProviderDashboard extends StatelessWidget {
final User user;
final Map<String, dynamic> profile;

const ServiceProviderDashboard({
super.key,
required this.user,
required this.profile,
});

@override
Widget build(BuildContext context) {
final approved = profile['verificationStatus'] == 'approved';

return RoleScaffold(
title: 'Service Provider Portal',
subtitle:
'Welcome, ${profile['businessName'] ?? profile['fullName'] ?? 'Provider'}',
icon: Icons.storefront_outlined,
destinations: const ['Bookings', 'Services'],
showWelcomeHeader: false,
children: [
// VERIFIED STATUS LEFT + MY REVIEWS RIGHT
Row(
children: [
Expanded(
child: VerificationBanner(
approved: approved,
role: 'Service Provider',
compact: true,
),
),
const SizedBox(width: 8),
_MyReviewsButton(
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => _ProviderReviewsScreen(
providerId: user.uid,
),
),
);
},
),
],
),

const SectionTitle('Manage Services'),

// ADD SERVICE + MY SERVICES
GridView.count(
crossAxisCount: 2,
shrinkWrap: true,
physics: const NeverScrollableScrollPhysics(),
crossAxisSpacing: 12,
mainAxisSpacing: 12,
  childAspectRatio: 1.10,
children: [
_DashboardActionCard(
title: 'Add a Service',
subtitle: 'Publish a new service',
icon: Icons.add_business_outlined,
color: Colors.deepPurple,
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => _AddServiceScreen(
providerId: user.uid,
enabled: approved,
),
),
);
},
),
_DashboardActionCard(
title: 'My Services',
subtitle: 'View and manage services',
icon: Icons.store_outlined,
color: Colors.indigo,
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => _MyServicesScreen(
providerId: user.uid,
enabled: approved,
),
),
);
},
),
],
),

const SizedBox(height: 15),
const SectionTitle('Booking Requests'),

_BookingManager(
key: const ValueKey('provider_booking_manager'),
providerId: user.uid,
enabled: approved,
showSummary: true,
),
],
);
}
}

// =====================================================
// MY REVIEWS BUTTON
// =====================================================

class _MyReviewsButton extends StatelessWidget {
final VoidCallback onTap;

const _MyReviewsButton({
required this.onTap,
});

@override
Widget build(BuildContext context) {
return Material(
color: Colors.amber.withValues(alpha: 0.10),
borderRadius: BorderRadius.circular(12),
child: InkWell(
onTap: onTap,
borderRadius: BorderRadius.circular(12),
child: Container(
padding: const EdgeInsets.symmetric(
horizontal: 11,
vertical: 12,
),
decoration: BoxDecoration(
borderRadius: BorderRadius.circular(12),
border: Border.all(
color: Colors.amber.withValues(alpha: 0.35),
),
),
child: const Row(
mainAxisSize: MainAxisSize.min,
children: [
Icon(
Icons.star_outline,
color: Colors.orange,
size: 19,
),
SizedBox(width: 5),
Text(
'My Reviews',
style: TextStyle(
color: Colors.black87,
fontSize: 12,
fontWeight: FontWeight.w700,
),
),
],
),
),
),
);
}
}

// =====================================================
// DASHBOARD ACTION CARD
// =====================================================

class _DashboardActionCard extends StatelessWidget {
final String title;
final String subtitle;
final IconData icon;
final Color color;
final VoidCallback onTap;

const _DashboardActionCard({
required this.title,
required this.subtitle,
required this.icon,
required this.color,
required this.onTap,
});

@override
Widget build(BuildContext context) {
return InkWell(
onTap: onTap,
borderRadius: BorderRadius.circular(15),
child: Container(
padding: const EdgeInsets.all(13),
decoration: BoxDecoration(
color: color.withValues(alpha: 0.07),
borderRadius: BorderRadius.circular(15),
border: Border.all(
color: color.withValues(alpha: 0.25),
),
),
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(icon, color: color, size: 30),
const SizedBox(height: 9),
Text(
title,
textAlign: TextAlign.center,
style: const TextStyle(
fontWeight: FontWeight.bold,
fontSize: 13,
),
),
const SizedBox(height: 5),
Text(
subtitle,
textAlign: TextAlign.center,
style: const TextStyle(
color: Colors.black54,
fontSize: 10,
),
),
const SizedBox(height: 6),
Icon(
Icons.arrow_forward,
color: color,
size: 17,
),
],
),
),
);
}
}

// =====================================================
// ADD SERVICE SCREEN
// =====================================================

class _AddServiceScreen extends StatelessWidget {
final String providerId;
final bool enabled;

const _AddServiceScreen({
required this.providerId,
required this.enabled,
});

@override
Widget build(BuildContext context) {
return Scaffold(
backgroundColor: _providerBackground,
appBar: AppBar(
title: const Text('Add a Service'),
backgroundColor: _providerPurple,
foregroundColor: Colors.white,
),
body: SafeArea(
child: ListView(
padding: const EdgeInsets.all(16),
children: [
const Text(
'Enter your service information and submit it for Admin approval.',
style: TextStyle(color: Colors.black54),
),
const SizedBox(height: 15),
_AddServiceForm(
providerId: providerId,
enabled: enabled,
),
],
),
),
);
}
}

// =====================================================
// MY SERVICES SCREEN
// =====================================================

class _MyServicesScreen extends StatelessWidget {
final String providerId;
final bool enabled;

const _MyServicesScreen({
required this.providerId,
required this.enabled,
});

@override
Widget build(BuildContext context) {
return Scaffold(
backgroundColor: _providerBackground,
appBar: AppBar(
title: const Text('My Services'),
backgroundColor: _providerPurple,
foregroundColor: Colors.white,
),
body: SafeArea(
child: ListView(
padding: const EdgeInsets.all(16),
children: [
const Text(
'Your Published Services',
style: TextStyle(
fontSize: 19,
fontWeight: FontWeight.bold,
),
),
const SizedBox(height: 6),
const Text(
'View your services, manage availability and submit edits for Admin approval.',
style: TextStyle(color: Colors.black54),
),
const SizedBox(height: 15),
_ProviderServices(
providerId: providerId,
enabled: enabled,
),
],
),
),
);
}
}

// =====================================================
// PROVIDER REVIEWS SCREEN
// =====================================================

class _ProviderReviewsScreen extends StatelessWidget {
final String providerId;

const _ProviderReviewsScreen({
required this.providerId,
});

@override
Widget build(BuildContext context) {
return Scaffold(
backgroundColor: _providerBackground,
appBar: AppBar(
title: const Text('My Reviews'),
backgroundColor: _providerPurple,
foregroundColor: Colors.white,
),
body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
stream: FirebaseFirestore.instance
    .collection('serviceReviews')
    .where('providerId', isEqualTo: providerId)
    .snapshots(),
builder: (context, snapshot) {
if (snapshot.hasError) {
return Center(
child: Text('Unable to load reviews: ${snapshot.error}'),
);
}

if (snapshot.connectionState == ConnectionState.waiting) {
return const Center(
child: CircularProgressIndicator(),
);
}

final reviews = snapshot.data?.docs ?? [];

if (reviews.isEmpty) {
return const Center(
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Icon(
Icons.rate_review_outlined,
size: 55,
color: Colors.grey,
),
SizedBox(height: 12),
Text(
'No reviews received yet.',
style: TextStyle(
fontSize: 16,
fontWeight: FontWeight.w600,
),
),
],
),
);
}

double totalRating = 0;

for (final doc in reviews) {
totalRating +=
(doc.data()['rating'] as num?)?.toDouble() ?? 0;
}

final averageRating = totalRating / reviews.length;
final sortedReviews = [...reviews];

sortedReviews.sort((a, b) {
final aDate = a.data()['createdAt'];
final bDate = b.data()['createdAt'];

final aTime = aDate is Timestamp
? aDate.millisecondsSinceEpoch
    : 0;

final bTime = bDate is Timestamp
? bDate.millisecondsSinceEpoch
    : 0;

return bTime.compareTo(aTime);
});

return ListView(
padding: const EdgeInsets.all(16),
children: [
Container(
padding: const EdgeInsets.all(20),
decoration: BoxDecoration(
color: _providerPurple.withValues(alpha: 0.08),
borderRadius: BorderRadius.circular(16),
border: Border.all(
color: _providerPurple.withValues(alpha: 0.20),
),
),
child: Column(
children: [
const Text(
'Overall Rating',
style: TextStyle(
fontSize: 16,
fontWeight: FontWeight.w600,
),
),
const SizedBox(height: 8),
Text(
averageRating.toStringAsFixed(1),
style: const TextStyle(
fontSize: 38,
fontWeight: FontWeight.bold,
color: _providerPurple,
),
),
Row(
mainAxisAlignment: MainAxisAlignment.center,
children: List.generate(5, (index) {
return Icon(
index < averageRating.round()
? Icons.star
    : Icons.star_border,
color: Colors.amber,
size: 25,
);
}),
),
const SizedBox(height: 8),
Text(
'${reviews.length} Customer Reviews',
style: const TextStyle(
color: Colors.black54,
),
),
],
),
),
const SizedBox(height: 20),
const Text(
'Customer Feedback',
style: TextStyle(
fontSize: 18,
fontWeight: FontWeight.bold,
),
),
const SizedBox(height: 12),
...sortedReviews.map((doc) {
final data = doc.data();

final rating =
(data['rating'] as num?)?.toInt() ?? 0;

final ownerName =
(data['ownerName'] ?? 'Pet Owner').toString();

final review =
(data['review'] ?? '').toString();

final serviceName =
(data['serviceName'] ?? 'Pet Service').toString();

return Card(
margin: const EdgeInsets.only(bottom: 12),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(14),
),
child: Padding(
padding: const EdgeInsets.all(15),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
const CircleAvatar(
backgroundColor: _providerBackground,
child: Icon(
Icons.person_outline,
color: _providerPurple,
),
),
const SizedBox(width: 10),
Expanded(
child: Text(
ownerName,
style: const TextStyle(
fontWeight: FontWeight.bold,
fontSize: 15,
),
),
),
Text(
'$rating/5',
style: const TextStyle(
fontWeight: FontWeight.bold,
color: _providerPurple,
),
),
],
),
const SizedBox(height: 8),
Row(
children: List.generate(5, (index) {
return Icon(
index < rating
? Icons.star
    : Icons.star_border,
color: Colors.amber,
size: 19,
);
}),
),
const SizedBox(height: 10),
Text(
'Service: $serviceName',
style: const TextStyle(
fontWeight: FontWeight.w600,
color: _providerPurple,
),
),
const SizedBox(height: 8),
Text(
review.isEmpty
? 'No written feedback.'
    : review,
style: const TextStyle(
fontSize: 14,
height: 1.4,
),
),
],
),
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
// BOOKING MANAGER
// =====================================================

class _BookingManager extends StatefulWidget {
final String providerId;
final bool enabled;
final bool showSummary;
final String? initialStatus;

const _BookingManager({
super.key,
required this.providerId,
required this.enabled,
this.showSummary = true,
this.initialStatus,
});

@override
State<_BookingManager> createState() => _BookingManagerState();
}

class _BookingManagerState extends State<_BookingManager> {
late Stream<QuerySnapshot<Map<String, dynamic>>> _bookingsStream;

@override
void initState() {
super.initState();
_createBookingsStream();
}

void _createBookingsStream() {
_bookingsStream = FirebaseFirestore.instance
    .collection('serviceBookings')
    .where('providerId', isEqualTo: widget.providerId)
    .snapshots();
}

@override
void didUpdateWidget(covariant _BookingManager oldWidget) {
super.didUpdateWidget(oldWidget);

if (oldWidget.providerId != widget.providerId) {
_createBookingsStream();
}
}

String _normalizedStatus(dynamic value) {
final status =
(value ?? 'pending').toString().trim().toLowerCase();

if (status == 'confirmed') return 'accepted';

return status;
}

DateTime _bookingDate(Map<String, dynamic> data) {
final value = data['scheduledAt'];

if (value is Timestamp) return value.toDate();
if (value is DateTime) return value;

return DateTime(2100);
}

String _formatDate(dynamic value) {
DateTime? date;

if (value is Timestamp) date = value.toDate();
if (value is DateTime) date = value;

if (date == null) return 'Not provided';

final day = date.day.toString().padLeft(2, '0');
final month = date.month.toString().padLeft(2, '0');

return '$day-$month-${date.year}';
}

String _formatTime(dynamic value) {
if (value is Timestamp) {
final date = value.toDate();
final hour = date.hour.toString().padLeft(2, '0');
final minute = date.minute.toString().padLeft(2, '0');
return '$hour:$minute';
}

if (value is String && value.trim().isNotEmpty) {
return value;
}

return 'Not provided';
}

Color _statusColor(String status) {
switch (status) {
case 'accepted':
return Colors.green;
case 'completed':
return Colors.blue;
case 'rejected':
return Colors.red;
default:
return Colors.orange;
}
}

Future<void> _updateBooking(
String bookingId,
String status,
) async {
final Map<String, dynamic> update = {
'status': status,
'updatedAt': FieldValue.serverTimestamp(),
};

if (status == 'accepted') {
update['acceptedAt'] = FieldValue.serverTimestamp();
} else if (status == 'rejected') {
update['rejectedAt'] = FieldValue.serverTimestamp();
} else if (status == 'completed') {
update['completedAt'] = FieldValue.serverTimestamp();
}

await FirebaseFirestore.instance
    .collection('serviceBookings')
    .doc(bookingId)
    .update(update);
}

// ===================================================
// BOOKING SUMMARY CARD
// ===================================================

Widget _summaryCard(
BuildContext context,
String title,
int count,
Color color,
IconData icon,
String status,
) {
return InkWell(
borderRadius: BorderRadius.circular(14),
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => _BookingStatusScreen(
providerId: widget.providerId,
enabled: widget.enabled,
status: status,
),
),
);
},
child: Container(
padding: const EdgeInsets.symmetric(
vertical: 16,
horizontal: 10,
),
decoration: BoxDecoration(
color: color.withValues(alpha: 0.06),
borderRadius: BorderRadius.circular(14),
border: Border.all(
color: color.withValues(alpha: 0.25),
),
),
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(icon, color: color, size: 25),
const SizedBox(height: 7),
Text(
count.toString(),
style: TextStyle(
fontSize: 23,
fontWeight: FontWeight.bold,
color: color,
),
),
const SizedBox(height: 4),
Text(
title,
textAlign: TextAlign.center,
style: const TextStyle(
fontSize: 12,
fontWeight: FontWeight.w600,
),
),
const SizedBox(height: 4),
Icon(Icons.arrow_forward, size: 16, color: color),
],
),
),
);
}

// ===================================================
// BOOKING DETAIL ROW
// ===================================================

Widget _detailRow(String title, String value) {
return Padding(
padding: const EdgeInsets.only(bottom: 12),
child: Row(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
SizedBox(
width: 112,
child: Text(
title,
style: const TextStyle(
color: Colors.black54,
fontWeight: FontWeight.w600,
),
),
),
Expanded(
child: Text(
value.isEmpty ? 'Not provided' : value,
style: const TextStyle(fontWeight: FontWeight.w500),
),
),
],
),
);
}

// ===================================================
// BOOKING DETAILS DIALOG
// ===================================================

Future<void> _showBookingDetails(
BuildContext context,
String bookingId,
Map<String, dynamic> data,
) async {
final status = _normalizedStatus(data['status']);

await showDialog(
context: context,
builder: (dialogContext) {
bool processing = false;

return StatefulBuilder(
builder: (context, setDialogState) {
Future<void> performAction(String newStatus) async {
setDialogState(() => processing = true);

try {
await _updateBooking(bookingId, newStatus);

if (!dialogContext.mounted) return;

Navigator.pop(dialogContext);

ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text(
'Booking ${newStatus.toUpperCase()} successfully.',
),
),
);
} catch (e) {
setDialogState(() => processing = false);

ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text('Unable to update booking: $e'),
),
);
}
}

return AlertDialog(
title: const Text(
'Booking Details',
style: TextStyle(fontWeight: FontWeight.bold),
),
content: SingleChildScrollView(
child: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.start,
children: [
_detailRow(
'Owner Name',
(data['ownerName'] ?? '').toString(),
),
_detailRow(
'Pet Name',
(data['petName'] ?? '').toString(),
),
_detailRow(
'Pet Type',
(data['petType'] ?? '').toString(),
),
_detailRow(
'Service',
(data['serviceName'] ?? '').toString(),
),
_detailRow(
'Service Type',
(data['serviceType'] ?? '').toString(),
),
_detailRow(
'Booking Date',
_formatDate(data['scheduledAt']),
),
_detailRow(
'Time',
_formatTime(data['timeSlot']),

),

_detailRow(
'Charges',
data['charge'] == null
? 'Not provided'
    : 'Rs. ${data['charge']}',
),
_detailRow(
'Additional Notes',
(data['notes'] ?? 'No additional notes').toString(),
),
const Divider(height: 20),
Row(
children: [
const Text(
'Current Status: ',
style: TextStyle(fontWeight: FontWeight.w600),
),
Text(
status.toUpperCase(),
style: TextStyle(
color: _statusColor(status),
fontWeight: FontWeight.bold,
),
),
],
),
],
),
),
actions: [
TextButton(
onPressed: processing
? null
    : () => Navigator.pop(dialogContext),
child: const Text('Close'),
),
if (status == 'pending') ...[
TextButton(
onPressed: processing
? null
    : () => performAction('rejected'),
child: const Text(
'Reject',
style: TextStyle(color: Colors.red),
),
),
ElevatedButton(
onPressed: processing
? null
    : () => performAction('accepted'),
style: ElevatedButton.styleFrom(
backgroundColor: _providerPurple,
foregroundColor: Colors.white,
),
child: const Text('Accept'),
),
],
if (status == 'accepted')
ElevatedButton(
onPressed: processing
? null
    : () => performAction('completed'),
style: ElevatedButton.styleFrom(
backgroundColor: Colors.green,
foregroundColor: Colors.white,
),
child: const Text('Mark Completed'),
),
],
);
},
);
},
);
}

// ===================================================
// BOOKING CARD
// ===================================================

Widget _bookingCard(
BuildContext context,
QueryDocumentSnapshot<Map<String, dynamic>> doc,
) {
final data = doc.data();
final status = _normalizedStatus(data['status']);

return Card(
margin: const EdgeInsets.only(bottom: 12),
elevation: 1,
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(14),
),
child: InkWell(
borderRadius: BorderRadius.circular(14),
onTap: () => _showBookingDetails(
context,
doc.id,
data,
),
child: Padding(
padding: const EdgeInsets.all(15),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
Expanded(
child: Text(
(data['serviceName'] ?? 'Service Booking').toString(),
style: const TextStyle(
fontWeight: FontWeight.bold,
fontSize: 15,
),
),
),
Container(
padding: const EdgeInsets.symmetric(
horizontal: 10,
vertical: 5,
),
decoration: BoxDecoration(
color: _statusColor(status).withValues(alpha: 0.10),
borderRadius: BorderRadius.circular(20),
),
child: Text(
status.toUpperCase(),
style: TextStyle(
color: _statusColor(status),
fontSize: 10,
fontWeight: FontWeight.bold,
),
),
),
],
),
const SizedBox(height: 9),
Text('Owner: ${data['ownerName'] ?? 'Not provided'}'),
Text('Pet: ${data['petName'] ?? 'Not provided'}'),
Text('Date: ${_formatDate(data['scheduledAt'])}'),
const SizedBox(height: 10),
const Row(
mainAxisAlignment: MainAxisAlignment.end,
children: [
Text(
'View Details',
style: TextStyle(
color: _providerPurple,
fontWeight: FontWeight.w600,
),
),
SizedBox(width: 5),
Icon(
Icons.arrow_forward_ios,
size: 13,
color: _providerPurple,
),
],
),
],
),
),
),
);
}

// ===================================================
// BOOKING MANAGER BUILD
// ===================================================

@override
Widget build(BuildContext context) {
return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
stream: _bookingsStream,
builder: (context, snapshot) {
if (snapshot.hasError) {
return const Center(
child: Text('Unable to load booking requests.'),
);
}

if (snapshot.connectionState == ConnectionState.waiting &&
!snapshot.hasData) {
return const Padding(
padding: EdgeInsets.all(20),
child: Center(child: CircularProgressIndicator()),
);
}

final bookings = snapshot.data?.docs.toList() ?? [];

bookings.sort((a, b) {
return _bookingDate(a.data()).compareTo(
_bookingDate(b.data()),
);
});

int countFor(String status) {
return bookings.where((doc) {
return _normalizedStatus(doc.data()['status']) == status;
}).length;
}

if (widget.showSummary) {
return GridView.count(
crossAxisCount: 2,
shrinkWrap: true,
physics: const NeverScrollableScrollPhysics(),
crossAxisSpacing: 12,
mainAxisSpacing: 12,
  childAspectRatio: 1.00,
children: [
_summaryCard(
context,
'Accepted',
countFor('accepted'),
Colors.green,
Icons.check_circle_outline,
'accepted',
),
_summaryCard(
context,
'Rejected',
countFor('rejected'),
Colors.red,
Icons.cancel_outlined,
'rejected',
),
_summaryCard(
context,
'Completed',
countFor('completed'),
Colors.blue,
Icons.task_alt,
'completed',
),
_summaryCard(
context,
'Pending',
countFor('pending'),
Colors.orange,
Icons.pending_actions,
'pending',
),
],
);
}

final selectedStatus = widget.initialStatus ?? 'pending';

final filteredBookings = bookings.where((doc) {
return _normalizedStatus(doc.data()['status']) ==
selectedStatus;
}).toList();

if (filteredBookings.isEmpty) {
return Container(
width: double.infinity,
padding: const EdgeInsets.all(22),
decoration: BoxDecoration(
color: const Color(0xFFF7F4FC),
borderRadius: BorderRadius.circular(14),
),
child: Text(
'No ${selectedStatus} bookings found.',
textAlign: TextAlign.center,
style: const TextStyle(color: Colors.black54),
),
);
}

return Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: filteredBookings
    .map((doc) => _bookingCard(context, doc))
    .toList(),
);
},
);
}
}

// =====================================================
// SEPARATE BOOKING STATUS SCREEN
// =====================================================

class _BookingStatusScreen extends StatelessWidget {
final String providerId;
final bool enabled;
final String status;

const _BookingStatusScreen({
required this.providerId,
required this.enabled,
required this.status,
});

String get screenTitle {
switch (status) {
case 'accepted':
return 'Accepted Requests';
case 'rejected':
return 'Rejected Requests';
case 'completed':
return 'Completed Requests';
default:
return 'Pending Requests';
}
}

@override
Widget build(BuildContext context) {
return Scaffold(
backgroundColor: _providerBackground,
appBar: AppBar(
title: Text(screenTitle),
backgroundColor: _providerPurple,
foregroundColor: Colors.white,
),
body: SafeArea(
child: ListView(
padding: const EdgeInsets.all(18),
children: [
_BookingManager(
key: ValueKey('booking_status_$status'),
providerId: providerId,
enabled: enabled,
showSummary: false,
initialStatus: status,
),
],
),
),
);
}
}

// =====================================================
// ADD SERVICE FORM
// =====================================================

class _AddServiceForm extends StatefulWidget {
final String providerId;
final bool enabled;

const _AddServiceForm({
required this.providerId,
required this.enabled,
});

@override
State<_AddServiceForm> createState() => _AddServiceFormState();
}

class _AddServiceFormState extends State<_AddServiceForm> {
final name = TextEditingController();
final description = TextEditingController();
final charge = TextEditingController();
final address = TextEditingController();
final city = TextEditingController();

final ImagePicker _picker = ImagePicker();

String type = 'Grooming';

XFile? selectedImage;
Uint8List? imageBytes;

double? latitude;
double? longitude;

bool saving = false;
bool gettingLocation = false;

@override
void dispose() {
name.dispose();
description.dispose();
charge.dispose();
address.dispose();
city.dispose();
super.dispose();
}

Future<void> _pickImage() async {
if (!widget.enabled || saving) return;

try {
final image = await _picker.pickImage(
source: ImageSource.gallery,
imageQuality: 80,
maxWidth: 1600,
);

if (image == null) return;

final bytes = await image.readAsBytes();

if (!mounted) return;

setState(() {
selectedImage = image;
imageBytes = bytes;
});
} catch (e) {
if (!mounted) return;

ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Could not select image: $e')),
);
}
}

Future<void> _getCurrentLocation() async {
if (!widget.enabled || saving || gettingLocation) return;

setState(() => gettingLocation = true);

try {
final serviceEnabled =
await Geolocator.isLocationServiceEnabled();

if (!serviceEnabled) {
throw Exception('Please enable location services on your device.');
}

LocationPermission permission =
await Geolocator.checkPermission();

if (permission == LocationPermission.denied) {
permission = await Geolocator.requestPermission();
}

if (permission == LocationPermission.denied) {
throw Exception('Location permission was denied.');
}

if (permission == LocationPermission.deniedForever) {
throw Exception(
'Location permission is permanently denied. Enable it from app settings.',
);
}

final position = await Geolocator.getCurrentPosition(
locationSettings: const LocationSettings(
accuracy: LocationAccuracy.high,
),
);

if (!mounted) return;

setState(() {
latitude = position.latitude;
longitude = position.longitude;
});

ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text('GPS location captured successfully.'),
),
);
} catch (e) {
if (!mounted) return;

ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Could not get location: $e')),
);
} finally {
if (mounted) {
setState(() => gettingLocation = false);
}
}
}

Future<void> save() async {
final serviceName = name.text.trim();
final serviceDescription = description.text.trim();
final serviceAddress = address.text.trim();
final serviceCity = city.text.trim();
final amount = double.tryParse(charge.text.trim());

if (serviceName.isEmpty ||
serviceAddress.isEmpty ||
serviceCity.isEmpty ||
amount == null ||
amount < 0) {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text(
'Enter service name, valid charge, address and city.',
),
),
);
return;
}

if (!widget.enabled || saving) return;

setState(() => saving = true);

try {
final user = FirebaseAuth.instance.currentUser;

if (user == null || user.uid != widget.providerId) {
throw Exception('Provider authentication is invalid.');
}

String imageUrl = '';

if (imageBytes != null && selectedImage != null) {
imageUrl = await CloudinaryService.uploadImage(
imageBytes!,
selectedImage!.name,
);
}

await FirebaseFirestore.instance
    .collection('providerServices')
    .add({
'providerId': widget.providerId,
'userId': widget.providerId,
'role': 'service_provider',
'verificationStatus': 'pending',
'hasPendingChanges': false,
'available': true,
'name': serviceName,
'description': serviceDescription,
'type': type,
'charge': amount,
'imageUrl': imageUrl,
'address': serviceAddress,
'city': serviceCity,
'latitude': latitude,
'longitude': longitude,
'createdAt': FieldValue.serverTimestamp(),
'updatedAt': FieldValue.serverTimestamp(),
});

name.clear();
description.clear();
charge.clear();
address.clear();
city.clear();

if (!mounted) return;

setState(() {
selectedImage = null;
imageBytes = null;
latitude = null;
longitude = null;
type = 'Grooming';
});

ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text(
'Service submitted successfully. Waiting for Admin approval.',
),
),
);
} catch (e) {
if (mounted) {
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Could not save service: $e')),
);
}
} finally {
if (mounted) {
setState(() => saving = false);
}
}
}

InputDecoration _decoration(String label, IconData icon) {
return InputDecoration(
labelText: label,
prefixIcon: Icon(icon),
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(12),
),
);
}

@override
Widget build(BuildContext context) {
final latitudeText = latitude?.toStringAsFixed(6);
final longitudeText = longitude?.toStringAsFixed(6);

return Card(
child: Padding(
padding: const EdgeInsets.all(14),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Align(
alignment: Alignment.centerLeft,
child: Text(
'Service / Shop Image',
style: Theme.of(context).textTheme.titleMedium,
),
),
const SizedBox(height: 10),
GestureDetector(
onTap: widget.enabled && !saving ? _pickImage : null,
child: Container(
height: 170,
width: double.infinity,
decoration: BoxDecoration(
color: Colors.deepPurple.withValues(alpha: 0.06),
borderRadius: BorderRadius.circular(14),
border: Border.all(
color: Colors.deepPurple.withValues(alpha: 0.25),
),
),
clipBehavior: Clip.antiAlias,
child: imageBytes != null
? Image.memory(
imageBytes!,
fit: BoxFit.cover,
width: double.infinity,
)
    : const Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(
Icons.add_a_photo_outlined,
size: 42,
color: Colors.deepPurple,
),
SizedBox(height: 8),
Text('Tap to select service image'),
SizedBox(height: 4),
Text(
'Choose an image from gallery',
style: TextStyle(
fontSize: 12,
color: Colors.grey,
),
),
],
),
),
),

// Separate Choose Image / Change Image button removed.
// Image can still be selected by tapping the image box.

const SizedBox(height: 18),
TextField(
controller: name,
enabled: widget.enabled && !saving,
decoration: _decoration(
'Service name',
Icons.design_services_outlined,
),
),
const SizedBox(height: 10),
DropdownButtonFormField<String>(
value: type,
decoration: _decoration(
'Service type',
Icons.category_outlined,
),
items: const [
DropdownMenuItem(
value: 'Grooming',
child: Text('Grooming'),
),
DropdownMenuItem(
value: 'Boarding',
child: Text('Boarding'),
),
],
onChanged: widget.enabled && !saving
? (value) {
setState(() => type = value ?? 'Grooming');
}
    : null,
),
const SizedBox(height: 10),
TextField(
controller: description,
enabled: widget.enabled && !saving,
maxLines: 2,
decoration: _decoration(
'Description',
Icons.description_outlined,
),
),
const SizedBox(height: 10),
TextField(
controller: charge,
enabled: widget.enabled && !saving,
keyboardType: const TextInputType.numberWithOptions(
decimal: true,
),
decoration: _decoration(
'Service charge',
Icons.payments_outlined,
),
),
const SizedBox(height: 18),
const Divider(),
Text(
'Service Location',
style: Theme.of(context).textTheme.titleMedium,
),
const SizedBox(height: 10),
TextField(
controller: address,
enabled: widget.enabled && !saving,
maxLines: 2,
decoration: _decoration(
'Complete shop / service address *',
Icons.location_on_outlined,
),
),
const SizedBox(height: 10),
TextField(
controller: city,
enabled: widget.enabled && !saving,
decoration: _decoration(
'City *',
Icons.location_city_outlined,
),
),
const SizedBox(height: 12),
OutlinedButton.icon(
onPressed: widget.enabled && !saving && !gettingLocation
? _getCurrentLocation
    : null,
icon: gettingLocation
? const SizedBox(
height: 18,
width: 18,
child: CircularProgressIndicator(strokeWidth: 2),
)
    : const Icon(Icons.my_location),
label: Text(
gettingLocation
? 'Getting GPS location...'
    : 'Use Current GPS Location',
),
),
if (latitude != null && longitude != null) ...[
const SizedBox(height: 8),
Container(
padding: const EdgeInsets.all(10),
decoration: BoxDecoration(
color: Colors.green.withValues(alpha: 0.08),
borderRadius: BorderRadius.circular(10),
),
child: Row(
children: [
const Icon(Icons.location_on, color: Colors.green),
const SizedBox(width: 8),
Expanded(
child: Text(
'GPS captured\n'
'Latitude: $latitudeText\n'
'Longitude: $longitudeText',
style: const TextStyle(fontSize: 12),
),
),
IconButton(
tooltip: 'Remove GPS location',
onPressed: saving
? null
    : () {
setState(() {
latitude = null;
longitude = null;
});
},
icon: const Icon(Icons.close),
),
],
),
),
],
const SizedBox(height: 18),
SizedBox(
width: double.infinity,
child: ElevatedButton.icon(
onPressed: widget.enabled && !saving ? save : null,
icon: saving
? const SizedBox(
height: 18,
width: 18,
child: CircularProgressIndicator(
color: Colors.white,
strokeWidth: 2,
),
)
    : const Icon(Icons.publish),
label: Text(
saving ? 'Publishing...' : 'Publish Service',
),
),
),
if (!widget.enabled)
const Padding(
padding: EdgeInsets.only(top: 8),
child: Text(
'Your account must be approved before publishing services.',
textAlign: TextAlign.center,
),
),
],
),
),
);
}
}

// =====================================================
// PROVIDER SERVICES
// =====================================================

class _ProviderServices extends StatelessWidget {
final String providerId;
final bool enabled;

const _ProviderServices({
required this.providerId,
required this.enabled,
});

static const Color _purple = _providerPurple;

Future<void> _changeAvailability(
BuildContext context,
DocumentReference reference,
bool value,
) async {
try {
await reference.update({
'available': value,
'updatedAt': FieldValue.serverTimestamp(),
});
} catch (e) {
if (context.mounted) {
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text('Could not update availability: $e'),
),
);
}
}
}

Future<void> _editService(
BuildContext context,
String serviceId,
Map<String, dynamic> service,
) async {
if (!enabled) return;

final nameController = TextEditingController(
text: (service['name'] ?? '').toString(),
);
final descriptionController = TextEditingController(
text: (service['description'] ?? '').toString(),
);
final chargeController = TextEditingController(
text: (service['charge'] ?? '').toString(),
);
final addressController = TextEditingController(
text: (service['address'] ?? '').toString(),
);
final cityController = TextEditingController(
text: (service['city'] ?? '').toString(),
);

String selectedType = (service['type'] ?? 'Grooming').toString();
bool saving = false;

try {
await showDialog(
context: context,
builder: (dialogContext) {
return StatefulBuilder(
builder: (context, setDialogState) {
Future<void> submitChanges() async {
final serviceName = nameController.text.trim();
final serviceDescription =
descriptionController.text.trim();
final amount = double.tryParse(
chargeController.text.trim(),
);
final serviceAddress = addressController.text.trim();
final serviceCity = cityController.text.trim();

if (serviceName.isEmpty ||
serviceDescription.isEmpty ||
amount == null ||
amount < 0 ||
serviceAddress.isEmpty ||
serviceCity.isEmpty) {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text(
'Please enter valid service name, description, '
'charges, address and city.',
),
),
);
return;
}

if (saving) return;

setDialogState(() => saving = true);

try {
final reference = FirebaseFirestore.instance
    .collection('providerServices')
    .doc(serviceId);

final currentUser = FirebaseAuth.instance.currentUser;

if (currentUser == null ||
currentUser.uid != providerId) {
throw Exception('Provider authentication is invalid.');
}

await FirebaseFirestore.instance.runTransaction(
(transaction) async {
final snapshot = await transaction.get(reference);

if (!snapshot.exists) {
throw Exception('Service not found.');
}

final currentData =
snapshot.data() as Map<String, dynamic>;

if (currentData['providerId'] != providerId) {
throw Exception('You cannot edit this service.');
}

if (currentData['verificationStatus'] != 'approved') {
throw Exception(
'Only approved services can be edited.',
);
}

if (currentData['hasPendingChanges'] == true) {
throw Exception(
'Your previous changes are awaiting Admin approval.',
);
}

transaction.update(reference, {
'pendingChanges': {
'name': serviceName,
'description': serviceDescription,
'type': selectedType,
'charge': amount,
'address': serviceAddress,
'city': serviceCity,
},
'hasPendingChanges': true,
'updatedAt': FieldValue.serverTimestamp(),
});
},
);

if (dialogContext.mounted) {
Navigator.pop(dialogContext);
}

if (context.mounted) {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text(
'Changes submitted for Admin approval.',
),
),
);
}
} catch (e) {
setDialogState(() => saving = false);

if (context.mounted) {
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text('Unable to submit changes: $e'),
),
);
}
}
}

return AlertDialog(
title: const Text(
'Edit Service',
style: TextStyle(fontWeight: FontWeight.bold),
),
content: SingleChildScrollView(
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
TextField(
controller: nameController,
enabled: !saving,
decoration: const InputDecoration(
labelText: 'Service Name',
),
),
const SizedBox(height: 10),
TextField(
controller: descriptionController,
enabled: !saving,
maxLines: 3,
decoration: const InputDecoration(
labelText: 'Description',
),
),
const SizedBox(height: 10),
DropdownButtonFormField<String>(
value: selectedType,
decoration: const InputDecoration(
labelText: 'Service Type',
),
items: const [
DropdownMenuItem(
value: 'Grooming',
child: Text('Grooming'),
),
DropdownMenuItem(
value: 'Boarding',
child: Text('Boarding'),
),
],
onChanged: saving
? null
    : (value) {
if (value != null) {
setDialogState(() {
selectedType = value;
});
}
},
),
const SizedBox(height: 10),
TextField(
controller: chargeController,
enabled: !saving,
keyboardType:
const TextInputType.numberWithOptions(
decimal: true,
),
decoration: const InputDecoration(
labelText: 'Service Charges',
prefixText: 'Rs. ',
),
),
const SizedBox(height: 10),
TextField(
controller: addressController,
enabled: !saving,
maxLines: 2,
decoration: const InputDecoration(
labelText: 'Service Address',
),
),
const SizedBox(height: 10),
TextField(
controller: cityController,
enabled: !saving,
decoration: const InputDecoration(
labelText: 'City',
),
),
const SizedBox(height: 16),
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: const Color(0xFFF5F0FF),
borderRadius: BorderRadius.circular(10),
),
child: const Row(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Icon(
Icons.info_outline,
color: _purple,
size: 20,
),
SizedBox(width: 8),
Expanded(
child: Text(
'Your changes will be sent to Admin '
'for approval. The currently published '
'service will remain unchanged until '
'Admin approves the changes.',
style: TextStyle(fontSize: 12),
),
),
],
),
),
],
),
),
actions: [
TextButton(
onPressed: saving
? null
    : () => Navigator.pop(dialogContext),
child: const Text('Cancel'),
),
ElevatedButton(
onPressed: saving ? null : submitChanges,
style: ElevatedButton.styleFrom(
backgroundColor: _purple,
foregroundColor: Colors.white,
),
child: saving
? const SizedBox(
height: 18,
width: 18,
child: CircularProgressIndicator(
color: Colors.white,
strokeWidth: 2,
),
)
    : const Text('Submit for Approval'),
),
],
);
},
);
},
);
} finally {
nameController.dispose();
descriptionController.dispose();
chargeController.dispose();
addressController.dispose();
cityController.dispose();
}
}

Widget _statusBadge(String status) {
final approved = status == 'approved';
final color = approved ? Colors.green : Colors.orange;

return Container(
padding: const EdgeInsets.symmetric(
horizontal: 10,
vertical: 5,
),
decoration: BoxDecoration(
color: color.withValues(alpha: 0.10),
borderRadius: BorderRadius.circular(20),
),
child: Text(
approved ? 'APPROVED' : 'PENDING APPROVAL',
style: TextStyle(
color: color,
fontSize: 10,
fontWeight: FontWeight.bold,
),
),
);
}

@override
Widget build(BuildContext context) {
return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
stream: FirebaseFirestore.instance
    .collection('providerServices')
    .where('providerId', isEqualTo: providerId)
    .snapshots(),
builder: (context, snap) {
if (snap.hasError) {
return Text('Unable to load services: ${snap.error}');
}

if (snap.connectionState == ConnectionState.waiting &&
!snap.hasData) {
return const Center(child: CircularProgressIndicator());
}

final docs = snap.data?.docs ?? [];

if (docs.isEmpty) {
return const Card(
child: ListTile(
leading: Icon(Icons.info_outline),
title: Text('No services published yet.'),
subtitle: Text(
'Your submitted services will appear here.',
),
),
);
}

return Column(
children: docs.map((doc) {
final data = doc.data();
final available = data['available'] == true;
final status =
(data['verificationStatus'] ?? 'pending').toString();
final hasPendingChanges =
data['hasPendingChanges'] == true;
final imageUrl =
(data['imageUrl'] ?? '').toString().trim();
final serviceAddress =
(data['address'] ?? '').toString().trim();
final serviceCity =
(data['city'] ?? '').toString().trim();
final serviceApproved = status == 'approved';

final canEdit = enabled &&
serviceApproved &&
!hasPendingChanges;

return Card(
clipBehavior: Clip.antiAlias,
margin: const EdgeInsets.only(bottom: 14),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
if (imageUrl.isNotEmpty)
Image.network(
imageUrl,
height: 170,
width: double.infinity,
fit: BoxFit.cover,
errorBuilder: (context, error, stackTrace) {
return Container(
height: 110,
color: Colors.deepPurple.withValues(alpha: 0.06),
alignment: Alignment.center,
child: const Icon(
Icons.broken_image_outlined,
size: 38,
),
);
},
)
else
Container(
height: 100,
width: double.infinity,
color: Colors.deepPurple.withValues(alpha: 0.06),
alignment: Alignment.center,
child: const Icon(
Icons.storefront_outlined,
size: 40,
color: Colors.deepPurple,
),
),
Padding(
padding: const EdgeInsets.all(14),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
Expanded(
child: Text(
(data['name'] ?? 'Unnamed service').toString(),
style: const TextStyle(
fontSize: 16,
fontWeight: FontWeight.bold,
),
),
),
_statusBadge(status),
],
),
const SizedBox(height: 10),
Text('Type: ${data['type'] ?? 'Service'}'),
Text('Charges: Rs. ${data['charge'] ?? 0}'),
if ((data['description'] ?? '')
    .toString()
    .isNotEmpty) ...[
const SizedBox(height: 6),
Text(
data['description'].toString(),
style: const TextStyle(color: Colors.black54),
),
],
const SizedBox(height: 10),
if (serviceAddress.isNotEmpty ||
serviceCity.isNotEmpty)
Row(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Icon(
Icons.location_on_outlined,
size: 19,
color: _purple,
),
const SizedBox(width: 6),
Expanded(
child: Text(
[
serviceAddress,
serviceCity,
].where((item) => item.isNotEmpty).join(', '),
style: const TextStyle(fontSize: 13),
),
),
],
),
const Divider(height: 24),
if (hasPendingChanges)
Container(
width: double.infinity,
padding: const EdgeInsets.all(10),
decoration: BoxDecoration(
color: Colors.orange.withValues(alpha: 0.08),
borderRadius: BorderRadius.circular(10),
),
child: const Row(
children: [
Icon(
Icons.hourglass_top,
color: Colors.orange,
size: 19,
),
SizedBox(width: 8),
Expanded(
child: Text(
'Edited changes are awaiting Admin approval.',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.w600,
),
),
),
],
),
)
else if (!serviceApproved)
const Text(
'Your service is waiting for Admin approval.',
style: TextStyle(
color: Colors.orange,
fontSize: 12,
fontWeight: FontWeight.w600,
),
),
const SizedBox(height: 10),
Row(
children: [
const Text(
'Availability',
style: TextStyle(fontWeight: FontWeight.w600),
),
const Spacer(),
Switch(
value: available,
activeThumbColor: _purple,
onChanged: enabled && serviceApproved
? (value) {
_changeAvailability(
context,
doc.reference,
value,
);
}
    : null,
),
],
),
const Divider(height: 12),
SizedBox(
width: double.infinity,
child: OutlinedButton.icon(
onPressed: canEdit
? () => _editService(
context,
doc.id,
data,
)
    : null,
icon: const Icon(Icons.edit_outlined),
label: const Text('Edit Service'),
),
),
if (!enabled)
const Text(
'Your provider account must be approved '
'before managing services.',
textAlign: TextAlign.center,
style: TextStyle(
fontSize: 11,
color: Colors.orange,
),
),
],
),
),
],
),
);
}).toList(),
);
},
);
}
}