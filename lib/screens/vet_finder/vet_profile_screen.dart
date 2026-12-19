import 'package:flutter/material.dart';
import 'package:pet_vision/models/vet_info.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/vet_finder/book_appointment_screen.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

import 'book_appointment_screen.dart';

class _SlotChoice {
  final DateTime day;
  final SlotWindow window;
  const _SlotChoice(this.day, this.window);
  String get label => '${isSameDay(day, DateTime.now()) ? 'Today' : 'Tomorrow'}\n(${fmtHour(window.start)} – ${fmtHour(window.end)})';
}

/// Screen 4 of the design: "Vet Profile" with available slots.
class VetProfileScreen extends StatefulWidget {
  final VetInfo vet;
  const VetProfileScreen({super.key, required this.vet});
  @override
  State<VetProfileScreen> createState() => _VetProfileScreenState();
}

class _VetProfileScreenState extends State<VetProfileScreen> {
  late final List<_SlotChoice> _slots;
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _slots = [];
    for (final day in [today, today.add(const Duration(days: 1))]) {
      for (final w in widget.vet.windows) {
        if (isSameDay(day, today) && w.end <= now.hour + 1) continue; // window already over
        _slots.add(_SlotChoice(day, w));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.vet;
    return Scaffold(
      backgroundColor: const Color(0xFFF4FAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4FAFA),
        centerTitle: true,
        title: const Text('Vet Profile', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
        Center(child: VetAvatar(url: v.photoUrl, radius: 62, verified: true)),
        const SizedBox(height: 14),
        Center(child: Text(v.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: pvInk))),
        Center(child: Text(v.clinic, style: const TextStyle(color: pvTeal, fontSize: 16))),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.star, color: Color(0xFFF5B301)),
          const SizedBox(width: 4),
          Text(v.ratingText, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ]),
        if (v.distanceKm != null)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.location_on, color: Colors.black45, size: 20),
            Text('${v.distanceKm!.toStringAsFixed(1)} km'),
          ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: pvTealSoft, borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text.rich(TextSpan(children: [
              const TextSpan(text: 'Qualification: ', style: TextStyle(fontWeight: FontWeight.w800)),
              TextSpan(text: v.qualification),
            ])),
            const SizedBox(height: 4),
            Text.rich(TextSpan(children: [
              const TextSpan(text: 'Experience: ', style: TextStyle(fontWeight: FontWeight.w800)),
              TextSpan(text: v.experienceText),
            ])),
          ]),
        ),
        const SizedBox(height: 20),
        Row(children: const [
          Icon(Icons.calendar_month_outlined, color: pvTeal),
          SizedBox(width: 8),
          Text('Available Slots', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 10),
        if (_slots.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No slots available right now.'))
        else
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.3,
            children: [
              for (var i = 0; i < _slots.length; i++)
                InkWell(
                  onTap: () => setState(() => _selected = i),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _selected == i ? pvTeal : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _selected == i ? pvTeal : const Color(0xFFD5E3E4)),
                    ),
                    child: Text(_slots[i].label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 13,
                            color: _selected == i ? Colors.white : pvInk,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 20),
        PvButton(
          label: 'Book Appointment',
          color: pvTeal,
          onPressed: _slots.isEmpty
              ? null
              : () {
            final s = _slots[_selected];
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => BookAppointmentScreen(vet: v, initialDate: s.day, initialWindow: s.window)),
            );
          },
        ),
      ]),
    );
  }
}
