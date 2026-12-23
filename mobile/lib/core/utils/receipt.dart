import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

/// Everything a booking receipt needs to be rendered and downloaded.
class BookingReceipt {
  const BookingReceipt({
    required this.reference,
    required this.propertyTitle,
    required this.agentName,
    required this.agentPhones,
    required this.date,
    required this.time,
    required this.people,
    this.notes,
  });

  final String reference;
  final String propertyTitle;
  final String agentName;
  final List<String> agentPhones;
  final String date;
  final String time;
  final int people;
  final String? notes;
}

/// Builds a single-page PDF receipt for a booked visit.
Future<Uint8List> buildBookingReceiptPdf(BookingReceipt receipt) async {
  final pw.Document doc = pw.Document();

  final PdfColor ink = PdfColor.fromHex('#0B0E1A');
  final PdfColor muted = PdfColor.fromHex('#6B7280');
  final PdfColor accent = PdfColor.fromHex('#FFD60A');
  final PdfColor line = PdfColor.fromHex('#E5E7EB');

  pw.Widget row(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 10),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.SizedBox(
          width: 120,
          child: pw.Text(
            label,
            style: pw.TextStyle(fontSize: 10, color: muted),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 11,
              color: ink,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(36),
      build: (pw.Context context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: ink,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(
                  'IMMO BURUNDI',
                  style: pw.TextStyle(
                    color: accent,
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Visit booking receipt',
                  style: const pw.TextStyle(color: PdfColors.white, fontSize: 11),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Visit reference',
            style: pw.TextStyle(fontSize: 10, color: muted),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            receipt.reference,
            style: pw.TextStyle(
              fontSize: 16,
              color: ink,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Container(height: 1, color: line),
          pw.SizedBox(height: 18),
          row('Property', receipt.propertyTitle),
          row('Date', receipt.date),
          row('Time', receipt.time),
          row('People', '${receipt.people}'),
          row(
            'Agent',
            receipt.agentName.isEmpty ? 'IMMO BURUNDI' : receipt.agentName,
          ),
          if (receipt.agentPhones.isNotEmpty)
            row('Contact', receipt.agentPhones.join('  •  ')),
          if (receipt.notes != null && receipt.notes!.isNotEmpty)
            row('Note', receipt.notes!),
          pw.SizedBox(height: 10),
          pw.Container(height: 1, color: line),
          pw.SizedBox(height: 14),
          pw.Text(
            'Please contact the agent at the number above to confirm your '
            'appointment. Keep this receipt for reference.',
            style: pw.TextStyle(fontSize: 9, color: muted),
          ),
        ],
      ),
    ),
  );

  return doc.save();
}

/// Generates the receipt PDF and opens the system share sheet so the user can
/// save it (Files/Drive), send it or print it.
Future<void> downloadBookingReceipt(BookingReceipt receipt) async {
  final Uint8List bytes = await buildBookingReceiptPdf(receipt);
  final String safeRef = receipt.reference.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
  await Share.shareXFiles(
    <XFile>[
      XFile.fromData(
        bytes,
        mimeType: 'application/pdf',
        name: 'visit-receipt-$safeRef.pdf',
      ),
    ],
    subject: 'Visit receipt ${receipt.reference}',
    text: 'Visit receipt for ${receipt.propertyTitle}',
  );
}
