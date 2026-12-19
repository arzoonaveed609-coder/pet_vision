import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pet_vision/models/vet_info.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/vet_finder/appointment_flow_screens.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

const visitReasons = ['Checkup', 'Vaccination', 'Skin issue', 'Injury', 'Digestive issue', 'Dental care', 'Other'];

/// Screen 5 of the design: "Book Appointment".
class BookAppointmentScreen extends StatefulWidget {
  final VetInfo vet;
  final DateTime initialDate;
  final SlotWindow initialWindow;
  const BookAppointmentScreen({super.key, required this.vet, required this.initialDate, required this.initialWindow});
  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  String? _petId, _petName, _petType, _reason;
  late DateTime _date = widget.initialDate;
  DateTime? _time; // start of the chosen hour
  bool _saving = false;
  final Set<int> _booked = {};

  @override
  void initState() {
    super.initState();
    final first = _hourSlots().where((s) => s.isAfter(DateTime.now())).toList();
    final inWindow = first.where((s) => s.hour >= widget.initialWindow.start && s.hour < widget.initialWindow.end);
    if (inWindow.isNotEmpty) _time = inWindow.first;
    _loadBooked();
  }

  /// Slots already taken (best effort: depends on Firestore rules allowing the read).
  Future<void> _loadBooked() async {
    try {
      final s = await FirebaseFirestore.instance
          .collection('appointments')
          .where('veterinarianId', isEqualTo: widget.vet.id)
          .get();
      for (final d in s.docs) {
        final m = d.data();
        final st = '${m['status'] ?? 'pending'}';
        final dt = tsToDate(m['appointmentDate']);
        if (dt != null && (st == 'pending' || st == 'accepted')) _booked.add(dt.millisecondsSinceEpoch);
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  List<DateTime> _hourSlots() {
    final out = <DateTime>[];
    for (final w in widget.vet.windows) {
      for (var h = w.start; h < w.end; h++) {
        out.add(DateTime(_date.year, _date.month, _date.day, h));
      }
    }
    return out;
  }

  Future<void> _pickPet(List<QueryDocumentSnapshot<Map<String, dynamic>>> pets) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final p in pets)
            ListTile(
              leading: PetAvatar(url: '${p.data()['imageUrl'] ?? ''}', radius: 22),
              title: Text('${p.data()['name'] ?? 'Pet'} (${p.data()['type'] ?? 'Pet'})'),
              onTap: () => Navigator.pop(ctx, p.id),
            ),
        ]),
      ),
    );
    if (id == null) return;
    final d = pets.firstWhere((p) => p.id == id).data();
    setState(() {
      _petId = id;
      _petName = '${d['name'] ?? 'Pet'}';
      _petType = '${d['type'] ?? 'Pet'}';
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(now) ? now : _date,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (d == null) return;
    setState(() {
      _date = d;
      _time = null;
    });
  }

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final slots = _hourSlots().where((s) => s.isAfter(now)).toList();
    if (slots.isEmpty) {
      pvSnack(context, 'No time slots left on this date. Choose another date.');
      return;
    }
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final s in slots)
            ListTile(
              enabled: !_booked.contains(s.millisecondsSinceEpoch),
              leading: const Icon(Icons.access_time, color: pvTeal),
              title: Text(slotLabel(s)),
              trailing: _booked.contains(s.millisecondsSinceEpoch) ? const Text('Booked') : null,
              onTap: () => Navigator.pop(ctx, s),
            ),
        ]),
      ),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _pickReason() async {
    final r = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final r in visitReasons)
            ListTile(leading: const Icon(Icons.medical_services_outlined, color: pvTeal), title: Text(r), onTap: () => Navigator.pop(ctx, r)),
        ]),
      ),
    );
    if (r == null) return;
    if (r != 'Other') {
      setState(() => _reason = r);
      return;
    }
    final c = TextEditingController();
    if (!mounted) return;
    final typed = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Visit reason'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'Describe the reason')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('OK')),
        ],
      ),
    );
    c.dispose();
    if (typed != null && typed.isNotEmpty) setState(() => _reason = typed);
  }

  Future<void> _confirm() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    if (_petId == null || _time == null || _reason == null) {
      pvSnack(context, 'Select pet, date, time and visit reason.');
      return;
    }
    setState(() => _saving = true);
    try {
      final t = _time!;
      final code =
          '#APPT${t.year}${t.month.toString().padLeft(2, '0')}${t.day.toString().padLeft(2, '0')}${(DateTime.now().millisecondsSinceEpoch % 1000).toString().padLeft(3, '0')}';
      final v = widget.vet;
      final ref = await FirebaseFirestore.instance.collection('appointments').add({
        'ownerId': user.uid,
        'ownerName': user.displayName ?? user.email ?? 'Pet Owner',
        'veterinarianId': v.id,
        'veterinarianName': v.name,
        'clinicName': v.clinic,
        'vetPhotoUrl': v.photoUrl,
        'petId': _petId,
        'petName': _petName,
        'petType': _petType,
        'reason': _reason,
        'appointmentDate': Timestamp.fromDate(t),
        'timeSlot': slotLabel(t),
        'appointmentCode': code,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => BookingPendingScreen(appointmentId: ref.id, code: code)),
      );
    } catch (e) {
      pvSnack(context, 'Booking failed: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _row(String label, String? value, String hint, IconData icon, VoidCallback onTap, {Widget? trailing}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 14, bottom: 8), child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: pvInk))),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFD5E3E4))),
            child: Row(children: [
              Icon(icon, color: pvTeal),
              const SizedBox(width: 12),
              Expanded(child: Text(value ?? hint, style: TextStyle(fontSize: 16, color: value == null ? Colors.black45 : pvInk))),
              trailing ?? const Icon(Icons.chevron_right, color: Colors.black54),
            ]),
          ),
        ),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF4FAFA),
    appBar: AppBar(
      backgroundColor: const Color(0xFFF4FAFA),
      centerTitle: true,
      title: const Text('Book Appointment', style: TextStyle(fontWeight: FontWeight.w700)),
    ),
    body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('pets').where('ownerId', isEqualTo: FirebaseAuth.instance.currentUser?.uid).snapshots(),
        builder: (context, snap) {
          final pets = snap.data?.docs ?? [];
          return _row('Select Pet', _petId == null ? null : '$_petName ($_petType)', pets.isEmpty && snap.hasData ? 'No pets added yet' : 'Select pet',
              Icons.pets, () {
                if (pets.isEmpty) {
                  pvSnack(context, 'Add a pet profile before booking.');
                } else {
                  _pickPet(pets);
                }
              }, trailing: const Icon(Icons.keyboard_arrow_down));
        },
      ),
      _row('Select Date', fmtDateLong(_date), 'Select date', Icons.calendar_today_outlined, _pickDate),
      _row('Select Time', _time == null ? null : slotLabel(_time!), 'Select time', Icons.access_time, _pickTime),
      _row('Visit Reason', _reason, 'Select visit reason', Icons.medical_services_outlined, _pickReason),
      const SizedBox(height: 28),
      PvButton(label: 'Confirm Booking', color: pvTeal, busy: _saving, onPressed: _confirm),
    ]),
  );
}
