import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show BuildContext, ScaffoldMessenger, SnackBar, Text, Colors;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../view/model/cv_model.dart';

class CvPdfService {
  /// Generates a professional multi-page PDF document bytes from CVModel
  static Future<Uint8List> generateCvPdf(CVModel cv) async {
    final pdf = pw.Document();

    final primaryColor = PdfColor.fromHex('#14B8A6'); // Teal accent
    final darkInk = PdfColor.fromHex('#0F172A');
    final mutedText = PdfColor.fromHex('#475569');
    final lightBg = PdfColor.fromHex('#F8FAFC');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (pw.Context context) => [
          // ── HEADER SECTION ─────────────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: lightBg,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  cv.fullName.isNotEmpty ? cv.fullName : 'Professional Candidate',
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: darkInk,
                  ),
                ),
                if (cv.targetRole.isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    cv.targetRole.toUpperCase(),
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ],
                pw.SizedBox(height: 10),
                pw.Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    if (cv.email.isNotEmpty)
                      pw.Text('Email: ${cv.email}', style: pw.TextStyle(fontSize: 9.5, color: mutedText)),
                    if (cv.phone.isNotEmpty)
                      pw.Text('Phone: ${cv.phone}', style: pw.TextStyle(fontSize: 9.5, color: mutedText)),
                    if (cv.location.isNotEmpty)
                      pw.Text('Location: ${cv.location}', style: pw.TextStyle(fontSize: 9.5, color: mutedText)),
                    if (cv.linkedin.isNotEmpty)
                      pw.Text('LinkedIn: ${cv.linkedin}', style: pw.TextStyle(fontSize: 9.5, color: mutedText)),
                    if (cv.github.isNotEmpty)
                      pw.Text('GitHub: ${cv.github}', style: pw.TextStyle(fontSize: 9.5, color: mutedText)),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // ── SKILLS ─────────────────────────────────────────────
          if (cv.skillList.isNotEmpty) ...[
            _pdfSectionHeader('SKILLS & CORE COMPETENCIES', primaryColor, darkInk),
            pw.SizedBox(height: 6),
            pw.Wrap(
              spacing: 6,
              runSpacing: 6,
              children: cv.skillList.map((skill) {
                return pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#EEF2FF'),
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Text(
                    skill,
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#3730A3'),
                    ),
                  ),
                );
              }).toList(),
            ),
            pw.SizedBox(height: 14),
          ],

          // ── EXPERIENCE ─────────────────────────────────────────
          if (cv.experienceItems.isNotEmpty) ...[
            _pdfSectionHeader('WORK EXPERIENCE', primaryColor, darkInk),
            pw.SizedBox(height: 6),
            ...cv.experienceItems.map((item) {
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('• ', style: pw.TextStyle(fontSize: 10, color: primaryColor, fontWeight: pw.FontWeight.bold)),
                    pw.Expanded(
                      child: pw.Text(
                        item,
                        style: pw.TextStyle(fontSize: 10, color: darkInk, height: 1.3),
                      ),
                    ),
                  ],
                ),
              );
            }),
            pw.SizedBox(height: 14),
          ],

          // ── PROJECTS ───────────────────────────────────────────
          if (cv.projectItems.isNotEmpty) ...[
            _pdfSectionHeader('TECHNICAL PROJECTS & ACHIEVEMENTS', primaryColor, darkInk),
            pw.SizedBox(height: 6),
            ...cv.projectItems.map((proj) {
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 6),
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: lightBg,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  proj,
                  style: pw.TextStyle(fontSize: 9.5, color: darkInk, height: 1.35),
                ),
              );
            }),
            pw.SizedBox(height: 14),
          ],

          // ── EDUCATION ──────────────────────────────────────────
          if (cv.educationItems.isNotEmpty) ...[
            _pdfSectionHeader('EDUCATION & QUALIFICATIONS', primaryColor, darkInk),
            pw.SizedBox(height: 6),
            ...cv.educationItems.map((edu) {
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Row(
                  children: [
                    pw.Text('🎓 ', style: const pw.TextStyle(fontSize: 9)),
                    pw.Expanded(
                      child: pw.Text(
                        edu,
                        style: pw.TextStyle(fontSize: 10, color: darkInk, fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              );
            }),
            pw.SizedBox(height: 14),
          ],

          // ── CERTIFICATIONS ─────────────────────────────────────
          if (cv.certificationItems.isNotEmpty) ...[
            _pdfSectionHeader('CERTIFICATIONS & LICENSES', primaryColor, darkInk),
            pw.SizedBox(height: 6),
            ...cv.certificationItems.map((cert) {
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Row(
                  children: [
                    pw.Text('📜 ', style: const pw.TextStyle(fontSize: 9)),
                    pw.Expanded(
                      child: pw.Text(
                        cert,
                        style: pw.TextStyle(fontSize: 9.5, color: darkInk),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _pdfSectionHeader(String title, PdfColor accent, PdfColor text) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: text,
            letterSpacing: 0.5,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Container(
          height: 2,
          width: 40,
          color: accent,
        ),
      ],
    );
  }

  /// Exports PDF document bytes to device file storage and opens native share sheet
  static Future<void> exportAndShareCvPdf(BuildContext context, CVModel cv) async {
    try {
      final pdfBytes = await generateCvPdf(cv);

      final safeName = (cv.fullName.isNotEmpty ? cv.fullName : 'My_CV')
          .replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      final fileName = '${safeName}_Resume.pdf';

      if (kIsWeb) {
        // Web printing / PDF download
        await Printing.sharePdf(bytes: pdfBytes, filename: fileName);
      } else {
        // Mobile / Desktop native file share
        final outputDir = await getTemporaryDirectory();
        final filePath = '${outputDir.path}/$fileName';
        final file = File(filePath);
        await file.writeAsBytes(pdfBytes);

        final xFile = XFile(filePath);
        await Share.shareXFiles(
          [xFile],
          text: 'Here is my CV generated via Sopaan App for ${cv.targetRole}.',
          subject: '$fileName - CV Resume',
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not export or share PDF: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  /// Opens native print dialog & PDF layout preview
  static Future<void> previewAndPrintCvPdf(BuildContext context, CVModel cv) async {
    try {
      final pdfBytes = await generateCvPdf(cv);
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
        name: '${cv.fullName}_CV',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open print preview: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }
}
