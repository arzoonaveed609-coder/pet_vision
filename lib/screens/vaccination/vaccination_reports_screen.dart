
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'package:pet_vision/models/vaccination_model.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/services/vaccination_pdf.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

// =====================================================
// VACCINATION REPORT SCREEN
// Shows report only for the selected pet.
// =====================================================

class ReportsScreen extends StatelessWidget {
  final String petId;

  const ReportsScreen({
    super.key,
    required this.petId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Vaccination Report',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: StreamBuilder<List<VaccinationRecord>>(
        stream: VaccinationService.watch(petId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Could not load vaccination report:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: pvPurple,
              ),
            );
          }

          final records = snapshot.data!.toList()
            ..sort((a, b) => a.date.compareTo(b.date));

          final upcoming = records
              .where((record) => record.isUpcoming)
              .toList();

          final completed = records.length - upcoming.length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            children: [
              // Selected pet information
              PetHeaderCard(
                petId: petId,
                showGender: false,
              ),

              const SizedBox(height: 20),

              // Summary
              _ReportSummary(
                total: records.length,
                completed: completed,
                upcoming: upcoming.length,
              ),

              const SizedBox(height: 22),

              // Next vaccination
              const Text(
                'Next Vaccination',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: pvInk,
                ),
              ),

              const SizedBox(height: 10),

              _NextVaccinationCard(
                record: upcoming.isEmpty ? null : upcoming.first,
              ),

              const SizedBox(height: 22),

              // All vaccination records
              const Text(
                'Vaccination Records',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: pvInk,
                ),
              ),

              const SizedBox(height: 10),

              if (records.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: pvLavender,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.vaccines_outlined,
                        size: 38,
                        color: pvPurple,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No vaccination records available.',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final record in records.reversed)
                  _VaccinationReportCard(record: record),

              const SizedBox(height: 20),

              // Export
              PvButton(
                label: 'Export Vaccination Report',
                icon: Icons.file_download_outlined,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ExportReportScreen(
                        petId: petId,
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

// =====================================================
// REPORT SUMMARY
// =====================================================

class _ReportSummary extends StatelessWidget {
  final int total;
  final int completed;
  final int upcoming;

  const _ReportSummary({
    required this.total,
    required this.completed,
    required this.upcoming,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = total == 0
        ? 0
        : (completed / total * 100).round();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pvLavender,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vaccination Summary',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: pvInk,
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: CustomPaint(
                  painter: _DonutPainter(
                    completed: completed,
                    upcoming: upcoming,
                  ),
                  child: Center(
                    child: Text(
                      '$percentage%',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: pvInk,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 20),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SummaryLegend(
                      color: pvPurple,
                      label: 'Total',
                      count: total,
                    ),
                    const SizedBox(height: 12),
                    _SummaryLegend(
                      color: pvGreen,
                      label: 'Completed',
                      count: completed,
                    ),
                    const SizedBox(height: 12),
                    _SummaryLegend(
                      color: pvOrange,
                      label: 'Upcoming',
                      count: upcoming,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryLegend extends StatelessWidget {
  final Color color;
  final String label;
  final int count;

  const _SummaryLegend({
    required this.color,
    required this.label,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label ($count)',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// =====================================================
// DONUT CHART
// =====================================================

class _DonutPainter extends CustomPainter {
  final int completed;
  final int upcoming;

  _DonutPainter({
    required this.completed,
    required this.upcoming,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;

    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );

    final basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0xFFE3DDF3);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      basePaint,
    );

    final total = completed + upcoming;

    if (total == 0) return;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    final completedSweep =
        math.pi * 2 * completed / total;

    paint.color = pvGreen;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      completedSweep,
      false,
      paint,
    );

    paint.color = pvOrange;

    canvas.drawArc(
      rect,
      -math.pi / 2 + completedSweep,
      math.pi * 2 - completedSweep,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.completed != completed ||
        oldDelegate.upcoming != upcoming;
  }
}

// =====================================================
// NEXT VACCINATION
// =====================================================

class _NextVaccinationCard extends StatelessWidget {
  final VaccinationRecord? record;

  const _NextVaccinationCard({
    required this.record,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE8E3F2),
        ),
      ),
      child: record == null
          ? const Row(
        children: [
          Icon(
            Icons.event_available,
            color: pvPurple,
            size: 30,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'No upcoming vaccination.',
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      )
          : Row(
        children: [
          const Icon(
            Icons.vaccines,
            color: pvPurple,
            size: 32,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record!.displayName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(fmtDateShort(record!.date)),
              ],
            ),
          ),
          const Icon(
            Icons.schedule,
            color: pvOrange,
          ),
        ],
      ),
    );
  }
}

// =====================================================
// VACCINATION REPORT CARD
// =====================================================

class _VaccinationReportCard extends StatelessWidget {
  final VaccinationRecord record;

  const _VaccinationReportCard({
    required this.record,
  });

  @override
  Widget build(BuildContext context) {
    final upcoming = record.isUpcoming;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pvLavender.withOpacity(.55),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE2D9F4),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(
              upcoming
                  ? Icons.schedule
                  : Icons.check_circle_outline,
              color: upcoming ? pvOrange : pvGreen,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.displayName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: pvInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(fmtDateShort(record.date)),
                if (record.notes.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    record.notes,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(width: 6),

          Text(
            upcoming ? 'Upcoming' : 'Completed',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: upcoming ? pvOrange : pvGreen,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// EXPORT REPORT
// =====================================================

class ExportReportScreen extends StatefulWidget {
  final String petId;

  const ExportReportScreen({
    super.key,
    required this.petId,
  });

  @override
  State<ExportReportScreen> createState() =>
      _ExportReportScreenState();
}

class _BuiltReport {
  final String name;
  final Uint8List bytes;

  const _BuiltReport(
      this.name,
      this.bytes,
      );
}

class _ExportReportScreenState
    extends State<ExportReportScreen> {
  bool _busy = false;

  Future<_BuiltReport> _buildReport() async {
    final petSnapshot = await FirebaseFirestore.instance
        .collection('pets')
        .doc(widget.petId)
        .get();

    if (!petSnapshot.exists) {
      throw Exception('Pet record not found.');
    }

    final pet = petSnapshot.data() ?? {};

    final records = await VaccinationService.fetch(
      widget.petId,
    );

    final petName = '${pet['name'] ?? 'Pet'}';

    final bytes = await buildVaccinationPdf(
      petName: petName,
      petInfo: petSubtitle(pet),
      records: records,
    );

    return _BuiltReport(petName, bytes);
  }

  String _fileName(String petName) {
    final safeName = petName
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

    return 'PetVision_${safeName}_Vaccination_Report.pdf';
  }

  Future<void> _download() async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      final report = await _buildReport();

      await Printing.layoutPdf(
        name: _fileName(report.name),
        onLayout: (_) async => report.bytes,
      );
    } catch (e) {
      if (!mounted) return;

      pvSnack(
        context,
        'Could not create PDF: $e',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _share() async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      final report = await _buildReport();

      await Printing.sharePdf(
        bytes: report.bytes,
        filename: _fileName(report.name),
      );
    } catch (e) {
      if (!mounted) return;

      pvSnack(
        context,
        'Could not share report: $e',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Export Vaccination Report',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),

            const Icon(
              Icons.description_outlined,
              size: 120,
              color: pvPurple,
            ),

            const SizedBox(height: 22),

            const Text(
              'Export Vaccination Report',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: pvInk,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              "Download or share your pet's vaccination records.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15),
            ),

            const SizedBox(height: 28),

            PvButton(
              label: 'Download PDF',
              icon: Icons.download,
              busy: _busy,
              onPressed: _busy ? null : _download,
            ),

            const SizedBox(height: 12),

            PvButton(
              label: 'Share Report',
              icon: Icons.share,
              outlined: true,
              busy: _busy,
              onPressed: _busy ? null : _share,
            ),

            const Spacer(),
          ],
        ),
      ),
    );
  }
}
