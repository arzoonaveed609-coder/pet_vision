import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/providers/navigation_provider.dart';
import 'package:pet_vision/models/vaccination_model.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/screens/vaccination/vaccination_reports_screen.dart';
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Screen 1 of Fig 3.3 / Fig 3.5: menu with Dashboard, Vaccination Management, Reports, Settings, About.
class PetVisionMenuScreen extends StatefulWidget {
  /// 'vaccination' or 'reports' – which entry is highlighted when the menu opens.
  final String selected;
  const PetVisionMenuScreen({super.key, this.selected = 'vaccination'});
  @override
  State<PetVisionMenuScreen> createState() => _PetVisionMenuScreenState();
}

class _PetVisionMenuScreenState extends State<PetVisionMenuScreen> {
  late String _selected = widget.selected;

  Future<void> _open(String key) async {
    setState(() => _selected = key);
    switch (key) {
      case 'dashboard':
        Navigator.of(context).popUntil((r) => r.isFirst);
        break;
      case 'vaccination':
        final id = await pickPetId(context);
        if (id != null && mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => VaccinationScheduleScreen(petId: id)));
        }
        break;
      case 'reports':
        final id = await pickPetId(context);
        if (id != null && mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => ReportsScreen(petId: id)));
        }
        break;
      case 'settings':
      // Settings = account / profile tab of the app.
        context.read<NavigationProvider>().select(4);
        Navigator.of(context).popUntil((r) => r.isFirst);
        break;
      case 'about':
        showAboutDialog(
          context: context,
          applicationName: 'PetVision',
          applicationVersion: '1.0.0',
          applicationIcon: const Icon(Icons.pets, color: pvPurple, size: 36),
          children: const [Text('Smart Care. Healthy Paws.')],
        );
        break;
    }
  }

  Widget _item(String key, String label, IconData icon) {
    final on = _selected == key;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => _open(key),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: on ? pvPurple : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8E3F2)),
          ),
          child: Row(children: [
            Icon(icon, color: on ? Colors.white : pvPurple),
            const SizedBox(width: 16),
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: on ? Colors.white : pvInk)),
            ),
            if (on) const Icon(Icons.arrow_forward, color: Colors.white70),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF1EEFB),
    bottomNavigationBar: const PvBottomBar(items: [
      PvBarItem('Home', Icons.home_outlined, 0),
      PvBarItem('Pets', Icons.pets_outlined, 1),
      PvBarItem('Health', Icons.favorite_border, 2),
      PvBarItem('Profile', Icons.person_outline, 4),
    ]),
    body: SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back)),
        ),
        const Center(child: Icon(Icons.pets, color: pvPurple, size: 54)),
        const Center(child: Text('PetVision', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: pvPurple))),
        const Center(child: Text('Smart Care. Healthy Paws.', style: TextStyle(fontSize: 12))),
        const SizedBox(height: 22),
        _item('dashboard', 'Dashboard', Icons.home_rounded),
        _item('vaccination', 'Vaccination Management', Icons.vaccines),
        _item('reports', 'Reports', Icons.bar_chart_rounded),
        _item('settings', 'Settings', Icons.settings),
        _item('about', 'About', Icons.info),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
          CircleAvatar(radius: 46, backgroundColor: Color(0xFFFFE6B8), child: Icon(Icons.pets, size: 46, color: Color(0xFFC9852B))),
          SizedBox(width: 10),
          CircleAvatar(radius: 34, backgroundColor: Color(0xFFE2DDF0), child: Icon(Icons.pets, size: 34, color: Color(0xFF6B6485))),
        ]),
      ]),
    ),
  );
}

/// Screen 2 of Fig 3.3: "Vaccination Schedule".
class VaccinationScheduleScreen extends StatelessWidget {
  final String petId;
  const VaccinationScheduleScreen({super.key, required this.petId});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Vaccination Schedule', style: TextStyle(fontWeight: FontWeight.w700)),
      actions: [
        IconButton(
          tooltip: 'Add vaccine record',
          icon: const Icon(Icons.add_circle_outline, color: pvPurple),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddVaccineRecordScreen(petId: petId))),
        ),
      ],
    ),
    body: StreamBuilder<List<VaccinationRecord>>(
      stream: VaccinationService.watch(petId),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('Could not load vaccinations: ${snap.error}'));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: pvPurple));
        final all = snap.data!;
        final upcoming = all.where((r) => r.isUpcoming).toList();
        final done = all.where((r) => !r.isUpcoming).toList().reversed.toList();
        return ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 24), children: [
          PetHeaderCard(petId: petId),
          const SizedBox(height: 18),
          const Text('Upcoming Vaccinations', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: pvInk)),
          const SizedBox(height: 10),
          if (upcoming.isEmpty)
            const Card(elevation: 0, color: pvLavender, child: ListTile(title: Text('No upcoming vaccinations.')))
          else
            for (final r in upcoming)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: pvLavender, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFDCD3F3))),
                child: Row(children: [
                  const Icon(Icons.vaccines, color: pvPurple, size: 30),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r.displayName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(fmtDateShort(r.date)),
                    ]),
                  ),
                  if (r.dueSoon) const StatusChip(label: 'Due Soon', color: pvRed),
                ]),
              ),
          const SizedBox(height: 14),
          const Text('Other Vaccines', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: pvInk)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: pvLavender.withOpacity(.6), borderRadius: BorderRadius.circular(16)),
            child: done.isEmpty
                ? const Padding(padding: EdgeInsets.all(12), child: Text('No completed vaccines yet.'))
                : Column(children: [
              for (final r in done)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(children: [
                    const Icon(Icons.check_circle, color: pvGreen),
                    const SizedBox(width: 12),
                    Expanded(child: Text('${r.vaccine} – Completed', style: const TextStyle(fontSize: 15))),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 22),
          PvButton(
            label: 'View Details',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VaccinationHistoryScreen(petId: petId))),
          ),
        ]);
      },
    ),
  );
}

/// Screen 3 of Fig 3.3: "Add Vaccine Record".
class AddVaccineRecordScreen extends StatefulWidget {
  final String petId;
  const AddVaccineRecordScreen({super.key, required this.petId});
  @override
  State<AddVaccineRecordScreen> createState() => _AddVaccineRecordScreenState();
}

class _AddVaccineRecordScreenState extends State<AddVaccineRecordScreen> {
  final _notes = TextEditingController();
  Map<String, dynamic> _pet = {};
  String? _vaccine;
  DateTime? _date;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    FirebaseFirestore.instance.collection('pets').doc(widget.petId).get().then((d) {
      if (mounted) setState(() => _pet = d.data() ?? {});
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 20),
      lastDate: DateTime(now.year + 3),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    if (_vaccine == null || _date == null) {
      pvSnack(context, 'Select a vaccine and a date.');
      return;
    }
    setState(() => _saving = true);
    try {
      final name = '${_pet['name'] ?? 'Pet'}';
      await VaccinationService.add(
        petId: widget.petId,
        petName: name,
        vaccine: _vaccine!,
        date: _date!,
        notes: _notes.text,
      );
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => VaccinationAddedScreen(petName: name)));
    } catch (e) {
      pvSnack(context, 'Could not save record: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vaccines = vaccinesFor('${_pet['type'] ?? ''}');
    return Scaffold(
      appBar: AppBar(title: const Text('Add Vaccine Record', style: TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 24), children: [
        PetHeaderCard(petId: widget.petId),
        const SizedBox(height: 18),
        DropdownButtonFormField<String>(
          value: _vaccine,
          hint: const Text('Select Vaccine'),
          decoration: const InputDecoration(prefixIcon: Icon(Icons.vaccines, color: pvPurple)),
          items: [for (final v in vaccines) DropdownMenuItem(value: v, child: Text(v))],
          onChanged: (v) => setState(() => _vaccine = v),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.calendar_month, color: pvPurple)),
            child: Text(_date == null ? 'Select Date' : fmtDateShort(_date!),
                style: TextStyle(fontSize: 16, color: _date == null ? Colors.black54 : pvInk)),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _notes,
          maxLines: 2,
          decoration: const InputDecoration(hintText: 'Notes (Optional)', prefixIcon: Icon(Icons.edit, color: pvPurple)),
        ),
        const SizedBox(height: 22),
        PvButton(label: 'Save Record', busy: _saving, onPressed: _save),
        const SizedBox(height: 12),
        PvButton(label: 'Cancel', outlined: true, onPressed: _saving ? null : () => Navigator.pop(context)),
      ]),
    );
  }
}

/// Screen 4 of Fig 3.3: "Vaccination Added Successfully!".
class VaccinationAddedScreen extends StatelessWidget {
  final String petName;
  const VaccinationAddedScreen({super.key, required this.petName});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF1EEFB),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const Spacer(),
          const PvSuccessCircle(size: 110),
          const SizedBox(height: 24),
          const Text('Vaccination\nAdded Successfully!',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: pvInk)),
          const SizedBox(height: 10),
          Text("$petName's record has been updated.", textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 26),
          PvButton(label: 'OK', onPressed: () => Navigator.pop(context)),
          const Spacer(),
          const Icon(Icons.pets, size: 70, color: Color(0xFFD9CFF5)),
        ]),
      ),
    ),
  );
}

/// Screen 5 of Fig 3.3: "Vaccination History" timeline.
class VaccinationHistoryScreen extends StatelessWidget {
  final String petId;
  const VaccinationHistoryScreen({super.key, required this.petId});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Vaccination History', style: TextStyle(fontWeight: FontWeight.w700))),
    body: StreamBuilder<List<VaccinationRecord>>(
      stream: VaccinationService.watch(petId),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('Could not load history: ${snap.error}'));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: pvPurple));
        final list = snap.data!.reversed.toList();
        return ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 24), children: [
          PetHeaderCard(petId: petId),
          const SizedBox(height: 18),
          if (list.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No vaccination records yet.'))),
          for (var i = 0; i < list.length; i++) _TimelineTile(record: list[i], isLast: i == list.length - 1),
        ]);
      },
    ),
  );
}

class _TimelineTile extends StatelessWidget {
  final VaccinationRecord record;
  final bool isLast;
  const _TimelineTile({required this.record, required this.isLast});
  @override
  Widget build(BuildContext context) {
    final up = record.isUpcoming;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 26,
          child: Column(children: [
            const SizedBox(height: 6),
            Container(width: 12, height: 12, decoration: const BoxDecoration(color: pvPurple, shape: BoxShape.circle)),
            if (!isLast) Expanded(child: Container(width: 2, color: const Color(0xFFD5CBF2))),
          ]),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(record.displayName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  Text(fmtDateShort(record.date)),
                  Text(up ? '(Upcoming)' : '(Completed)', style: TextStyle(color: up ? pvRed : pvGreen, fontWeight: FontWeight.w600)),
                  if (record.notes.isNotEmpty) Text(record.notes, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                ]),
              ),
              if (!up) const Icon(Icons.check_circle, color: pvGreen, size: 30) else const Icon(Icons.schedule, color: pvOrange, size: 30),
            ]),
          ),
        ),
      ]),
    );
  }
}
