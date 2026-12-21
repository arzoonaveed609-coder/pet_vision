import 'dart:math' as math;
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pet_vision/models/vaccination_model.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/services/vaccination_pdf.dart';
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
/// Screen 2 of Fig 3.5: "Reports" with Vaccination / Health / Pets tabs.
class ReportsScreen extends StatefulWidget {
  final String petId;
  const ReportsScreen({super.key, required this.petId});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _tab = 0;

  Widget _chip(int i, String label) => Expanded(
    child: GestureDetector(
      onTap: () => setState(() => _tab = i),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _tab == i ? pvPurple : pvLavender,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: _tab == i ? Colors.white : pvInk)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reports', style: TextStyle(fontWeight: FontWeight.w700))),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
        child: Row(children: [_chip(0, 'Vaccination'), _chip(1, 'Health'), _chip(2, 'Pets')]),
      ),
      Expanded(
        child: IndexedStack(index: _tab, children: [
          _VaccinationSummaryTab(petId: widget.petId),
          _HealthTab(petId: widget.petId),
          const _PetsTab(),
        ]),
      ),
    ]),
  );
}

class _VaccinationSummaryTab extends StatelessWidget {
  final String petId;
  const _VaccinationSummaryTab({required this.petId});
  @override
  Widget build(BuildContext context) => StreamBuilder<List<VaccinationRecord>>(
    stream: VaccinationService.watch(petId),
    builder: (context, snap) {
      if (snap.hasError) return Center(child: Text('Could not load report: ${snap.error}'));
      if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: pvPurple));
      final all = snap.data!;
      final pending = all.where((r) => r.isUpcoming).toList();
      final completed = all.length - pending.length;
      final pct = all.isEmpty ? 0 : (completed / all.length * 100).round();
      return ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 24), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: pvLavender, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Vaccination Summary', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Row(children: [
              SizedBox(
                width: 120,
                height: 120,
                child: CustomPaint(
                  painter: _DonutPainter(completed: completed, pending: pending.length),
                  child: Center(child: Text('$pct%', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: pvInk))),
                ),
              ),
              const SizedBox(width: 22),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _legend(pvGreen, 'Completed', completed),
                  const SizedBox(height: 14),
                  _legend(pvOrange, 'Pending', pending.length),
                ]),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 20),
        const Text('Next Vaccination', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE8E3F2))),
          child: Row(children: [
            const Icon(Icons.vaccines, color: pvPurple, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: pending.isEmpty
                  ? const Text('No upcoming vaccination')
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(pending.first.displayName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text(fmtDateShort(pending.first.date)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 22),
        PvButton(
          label: 'View Detailed Report',
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailedReportScreen(petId: petId))),
        ),
      ]);
    },
  );

  Widget _legend(Color c, String label, int n) => Row(children: [
    Container(width: 14, height: 14, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
    const SizedBox(width: 8),
    Text('$label ($n)', style: const TextStyle(fontSize: 15)),
  ]);
}

class _DonutPainter extends CustomPainter {
  final int completed, pending;
  _DonutPainter({required this.completed, required this.pending});
  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0xFFE3DDF3);
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    final total = completed + pending;
    if (total == 0) return;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    final sweepDone = math.pi * 2 * completed / total;
    p.color = pvGreen;
    canvas.drawArc(rect, -math.pi / 2, sweepDone, false, p);
    p.color = pvOrange;
    canvas.drawArc(rect, -math.pi / 2 + sweepDone, math.pi * 2 - sweepDone, false, p);
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.completed != completed || old.pending != pending;
}

class _HealthTab extends StatelessWidget {
  final String petId;

  const _HealthTab({required this.petId});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Center(
        child: Text('Please login to view health records.'),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('medicalRecords')
          .where('ownerId', isEqualTo: uid)
          .where('petId', isEqualTo: petId)
          .snapshots(),

      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Text(
              'Could not load health records: ${snap.error}',
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: pvPurple),
          );
        }

        final docs = snap.data!.docs.toList()
          ..sort(
                (a, b) =>
                (tsToDate(b.data()['createdAt']) ??
                    DateTime(2000))
                    .compareTo(
                  tsToDate(a.data()['createdAt']) ??
                      DateTime(2000),
                ),
          );

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: pvLavender,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.medical_information_outlined,
                    color: pvPurple,
                    size: 34,
                  ),
                  const SizedBox(width: 14),
                  Text(
                    '${docs.length} health record${docs.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text('No health records yet.'),
                ),
              ),

            for (final d in docs.take(8))
              Card(
                elevation: 0,
                color: Colors.white,
                child: ListTile(
                  leading: const Icon(
                    Icons.healing,
                    color: pvPurple,
                  ),
                  title: Text(
                    '${d.data()['diagnosis'] ?? d.data()['recordType'] ?? 'Record'}',
                  ),
                  subtitle: Text(
                    tsToDate(
                      d.data()['createdAt'] ??
                          d.data()['date'],
                    ) ==
                        null
                        ? ''
                        : fmtDateShort(
                      tsToDate(
                        d.data()['createdAt'] ??
                            d.data()['date'],
                      )!,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}


class _PetsTab extends StatelessWidget {
  const _PetsTab();
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('pets').where('ownerId', isEqualTo: FirebaseAuth.instance.currentUser?.uid).snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return Center(child: Text('Could not load pets: ${snap.error}'));
      if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: pvPurple));
      final docs = snap.data!.docs;
      if (docs.isEmpty) return const Center(child: Text('No pets added yet.'));
      return ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 24), children: [
        for (final d in docs)
          Card(
            elevation: 0,
            color: Colors.white,
            child: ListTile(
              leading: PetAvatar(url: '${d.data()['imageUrl'] ?? ''}', radius: 22),
              title: Text('${d.data()['name'] ?? 'Pet'}'),
              subtitle: Text(petSubtitle(d.data())),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportsScreen(petId: d.id))),
            ),
          ),
      ]);
    },
  );
}

/// Screen 3 of Fig 3.5: "Detailed Report".
class DetailedReportScreen extends StatelessWidget {
  final String petId;
  const DetailedReportScreen({super.key, required this.petId});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Detailed Report', style: TextStyle(fontWeight: FontWeight.w700)),
      actions: [
        IconButton(
          tooltip: 'Export report',
          icon: const Icon(Icons.file_download_outlined, color: pvPurple),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ExportReportScreen(petId: petId))),
        ),
      ],
    ),
    body: StreamBuilder<List<VaccinationRecord>>(
      stream: VaccinationService.watch(petId),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('Could not load report: ${snap.error}'));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: pvPurple));
        final list = snap.data!.reversed.toList();
        return ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 24), children: [
          PetHeaderCard(petId: petId, showGender: false),
          const SizedBox(height: 18),
          const Text('Vaccination Records', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (list.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('No vaccination records yet.'))),
          for (final r in list)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: pvLavender.withOpacity(.55), borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(Icons.vaccines, color: pvPurple, size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.displayName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    Text(fmtDateShort(r.date)),
                  ]),
                ),
                Icon(r.isUpcoming ? Icons.schedule : Icons.check_circle, color: r.isUpcoming ? pvOrange : pvGreen, size: 28),
              ]),
            ),
        ]);
      },
    ),
  );
}

/// Screen 4 of Fig 3.5: "Export Report" (Download PDF / Share Report).
class ExportReportScreen extends StatefulWidget {
  final String petId;
  const ExportReportScreen({super.key, required this.petId});
  @override
  State<ExportReportScreen> createState() => _ExportReportScreenState();
}

class _BuiltReport {
  final String name;
  final Uint8List bytes;
  const _BuiltReport(this.name, this.bytes);
}

class _ExportReportScreenState extends State<ExportReportScreen> {
  bool _busy = false;

  Future<_BuiltReport> _build() async {
    final pet = (await FirebaseFirestore.instance.collection('pets').doc(widget.petId).get()).data() ?? {};
    final records = await VaccinationService.fetch(widget.petId);
    final name = '${pet['name'] ?? 'Pet'}';
    final bytes = await buildVaccinationPdf(petName: name, petInfo: petSubtitle(pet), records: records);
    return _BuiltReport(name, bytes);
  }

  Future<void> _download() async {
    setState(() => _busy = true);
    try {
      final r = await _build();
      final fileName = 'PetVision_${r.name}_Vaccination_Report.pdf';
      // Opens the system "Save as PDF" / print dialog so the user picks where to save it.
      final saved = await Printing.layoutPdf(
        name: fileName,
        onLayout: (_) async => r.bytes,
      );
      if (!mounted) return;
      if (saved) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportDownloadedScreen()));
      }
    } catch (e) {
      pvSnack(context, 'Could not create the PDF: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final r = await _build();
      await Printing.sharePdf(bytes: r.bytes, filename: 'PetVision_${r.name}_Vaccination_Report.pdf');
    } catch (e) {
      pvSnack(context, 'Could not share the report: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Export Report', style: TextStyle(fontWeight: FontWeight.w700))),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const Spacer(),
        Stack(alignment: Alignment.bottomRight, children: [
          const Icon(Icons.description_outlined, size: 130, color: pvPurple),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: pvPurple, shape: BoxShape.circle),
            child: const Icon(Icons.download, color: Colors.white, size: 28),
          ),
        ]),
        const SizedBox(height: 22),
        const Text('Export Vaccination Report', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: pvInk)),
        const SizedBox(height: 8),
        const Text("Download or share your pet's\nvaccination records.", textAlign: TextAlign.center, style: TextStyle(fontSize: 15)),
        const SizedBox(height: 26),
        PvButton(label: 'Download PDF', icon: Icons.download, busy: _busy, onPressed: _download),
        const SizedBox(height: 12),
        PvButton(label: 'Share Report', icon: Icons.share, outlined: true, onPressed: _busy ? null : _share),
        const Spacer(),
      ]),
    ),
  );
}

/// Screen 5 of Fig 3.5: "Report Downloaded!".
class ReportDownloadedScreen extends StatelessWidget {
  const ReportDownloadedScreen({super.key});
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
          const Text('Report Downloaded!', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: pvInk)),
          const SizedBox(height: 10),
          const Text('Your vaccination report\nhas been saved.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16)),
          const SizedBox(height: 26),
          PvButton(label: 'OK', onPressed: () => Navigator.pop(context)),
          const Spacer(),
          const Icon(Icons.pets, size: 70, color: Color(0xFFD9CFF5)),
        ]),
      ),
    ),
  );
}
