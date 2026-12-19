import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pet_vision/models/vaccination_model.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';

Future<Uint8List> buildVaccinationPdf({
  required String petName,
  required String petInfo,
  required List<VaccinationRecord> records,
}) async {
  final doc = pw.Document();
  final done = records.where((r) => !r.isUpcoming).length;
  final pending = records.length - done;

  pw.Widget cell(String t, {bool bold = false}) => pw.Padding(
    padding: const pw.EdgeInsets.all(6),
    child: pw.Text(t, style: pw.TextStyle(fontSize: 11, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
  );

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(32),
    build: (ctx) => [
      pw.Text('PetVision', style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF7252C7))),
      pw.Text('Vaccination Report', style: const pw.TextStyle(fontSize: 16)),
      pw.SizedBox(height: 16),
      pw.Text('Pet: $petName', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
      pw.Text(petInfo),
      pw.Text('Generated on: ${fmtDateShort(DateTime.now())}'),
      pw.SizedBox(height: 6),
      pw.Text('Completed: $done    Pending: $pending'),
      pw.SizedBox(height: 16),
      pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey500, width: .6),
        columnWidths: {
          0: const pw.FlexColumnWidth(3),
          1: const pw.FlexColumnWidth(2),
          2: const pw.FlexColumnWidth(2),
          3: const pw.FlexColumnWidth(3),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey300),
            children: [cell('Vaccine', bold: true), cell('Date', bold: true), cell('Status', bold: true), cell('Notes', bold: true)],
          ),
          for (final r in records)
            pw.TableRow(children: [
              cell(r.displayName),
              cell(fmtDateShort(r.date)),
              cell(r.isUpcoming ? 'Upcoming' : 'Completed'),
              cell(r.notes.isEmpty ? '-' : r.notes),
            ]),
        ],
      ),
    ],
  ));
  return doc.save();
}
