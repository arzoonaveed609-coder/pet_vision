import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/providers/navigation_provider.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// Jan 19, 2026
String fmtDateLong(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

/// 25 Dec 2026
String fmtDateShort(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// 09:00 AM
String fmtClock(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${h.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// 9 AM / 2 PM
String fmtHour(int h) => '${h % 12 == 0 ? 12 : h % 12} ${h < 12 ? 'AM' : 'PM'}';

/// 09:00 AM – 10:00 AM
String slotLabel(DateTime start, {int minutes = 60}) =>
    '${fmtClock(start)} – ${fmtClock(start.add(Duration(minutes: minutes)))}';

DateTime? tsToDate(dynamic v) => v is Timestamp ? v.toDate() : null;

bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String petSubtitle(Map<String, dynamic> d) {
  final type = '${d['type'] ?? 'Pet'}';
  final age = '${d['age'] ?? ''}'.trim();
  if (age.isEmpty) return type;
  return '$type • $age ${age == '1' ? 'Year' : 'Years'}';
}

void pvSnack(BuildContext context, String text) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

/// Lets the owner choose one of their pets (skips the sheet when there is only one).
Future<String?> pickPetId(BuildContext context) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return null;
  try {
    final snap = await FirebaseFirestore.instance
        .collection('pets')
        .where('ownerId', isEqualTo: user.uid)
        .get();
    if (!context.mounted) return null;
    if (snap.docs.isEmpty) {
      pvSnack(context, 'Add a pet profile first.');
      return null;
    }
    if (snap.docs.length == 1) return snap.docs.first.id;
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Select pet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          ...snap.docs.map((d) => ListTile(
            leading: PetAvatar(url: '${d.data()['imageUrl'] ?? ''}', radius: 22),
            title: Text('${d.data()['name'] ?? 'Pet'}'),
            subtitle: Text(petSubtitle(d.data())),
            onTap: () => Navigator.pop(ctx, d.id),
          )),
        ]),
      ),
    );
  } catch (e) {
    pvSnack(context, 'Could not load pets: $e');
    return null;
  }
}

class PetAvatar extends StatelessWidget {
  final String url;
  final double radius;
  const PetAvatar({super.key, required this.url, this.radius = 28});
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: pvLavender,
    backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
    onBackgroundImageError: url.isNotEmpty ? (_, __) {} : null,
    child: url.isEmpty ? Icon(Icons.pets, color: pvPurple, size: radius) : null,
  );
}

/// Header card used on all vaccination screens: photo, name + gender, "Dog • 2 Years".
class PetHeaderCard extends StatelessWidget {
  final String petId;
  final bool showGender;
  const PetHeaderCard({super.key, required this.petId, this.showGender = true});
  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('pets').doc(petId).snapshots(),
    builder: (context, snap) {
      final d = snap.data?.data() ?? {};
      final gender = '${d['gender'] ?? ''}'.toLowerCase();
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: pvLavender, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          PetAvatar(url: '${d['imageUrl'] ?? ''}', radius: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text('${d['name'] ?? 'Pet'}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: pvInk)),
                ),
                if (showGender && (gender == 'male' || gender == 'female')) ...[
                  const SizedBox(width: 6),
                  Icon(gender == 'male' ? Icons.male : Icons.female, color: pvPurple, size: 20),
                ],
              ]),
              const SizedBox(height: 2),
              Text(petSubtitle(d), style: const TextStyle(color: Colors.black54)),
            ]),
          ),
        ]),
      );
    },
  );
}

class PvSuccessCircle extends StatelessWidget {
  final Color color;
  final double size;
  final IconData icon;
  const PvSuccessCircle({super.key, this.color = pvPurple, this.size = 96, this.icon = Icons.check});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color, boxShadow: [
      BoxShadow(color: color.withOpacity(.28), blurRadius: 22, spreadRadius: 6),
    ]),
    child: Icon(icon, color: Colors.white, size: size * .55),
  );
}

class PvButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final bool outlined;
  final bool busy;
  const PvButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = pvPurple,
    this.outlined = false,
    this.busy = false,
  });
  @override
  Widget build(BuildContext context) {
    final child = busy
        ? SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(strokeWidth: 2, color: outlined ? color : Colors.white))
        : Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
      Flexible(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
    ]);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    return SizedBox(
      width: double.infinity,
      child: outlined
          ? OutlinedButton(
          onPressed: busy ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color.withOpacity(.5)),
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: shape,
          ),
          child: child)
          : ElevatedButton(
          onPressed: busy ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: shape,
          ),
          child: child),
    );
  }
}

class VetAvatar extends StatelessWidget {
  final String url;
  final double radius;
  final bool verified;
  const VetAvatar({super.key, required this.url, this.radius = 34, this.verified = false});
  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
    CircleAvatar(
      radius: radius,
      backgroundColor: pvTealSoft,
      backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
      onBackgroundImageError: url.isNotEmpty ? (_, __) {} : null,
      child: url.isEmpty ? Icon(Icons.medical_services_outlined, color: pvTeal, size: radius) : null,
    ),
    if (verified)
      Positioned(
        right: -2,
        bottom: -2,
        child: Container(
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: Icon(Icons.verified, color: pvGreen, size: radius * .6),
        ),
      ),
  ]);
}

Color statusColor(String status) {
  switch (status) {
    case 'accepted':
    case 'completed':
      return pvGreen;
    case 'rejected':
      return pvRed;
    default:
      return pvOrange;
  }
}

String statusLabel(String status) {
  switch (status) {
    case 'accepted':
      return 'Accepted';
    case 'completed':
      return 'Completed';
    case 'rejected':
      return 'Rejected';
    default:
      return 'Pending';
  }
}

class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const StatusChip({super.key, required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: color.withOpacity(.14), borderRadius: BorderRadius.circular(20)),
    child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
  );
}

/// Bottom bar used on pushed screens that the design shows with a tab bar.
class PvBottomBar extends StatelessWidget {
  /// label, icon, shell tab index (or -1 for a custom action)
  final List<PvBarItem> items;
  final int selected;
  final Color accent;
  const PvBottomBar({super.key, required this.items, this.selected = 0, this.accent = pvPurple});
  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: selected,
    backgroundColor: Colors.white,
    indicatorColor: accent.withOpacity(.14),
    onDestinationSelected: (i) {
      final item = items[i];
      if (item.onTap != null) {
        item.onTap!(context);
        return;
      }
      context.read<NavigationProvider>().select(item.tab);
      Navigator.of(context).popUntil((r) => r.isFirst);
    },
    destinations: [
      for (final it in items) NavigationDestination(icon: Icon(it.icon), label: it.label),
    ],
  );
}

class PvBarItem {
  final String label;
  final IconData icon;
  final int tab;
  final void Function(BuildContext)? onTap;
  const PvBarItem(this.label, this.icon, this.tab, {this.onTap});
}
