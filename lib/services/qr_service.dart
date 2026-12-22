import 'dart:io';
import 'dart:ui' as ui;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QrService {
  Future<String> saveQrImageLocally(String cowId, String qrToken) async {
    final qrValidationResult = QrValidator.validate(
      data: qrToken,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.H,
    );
    final qrCode = qrValidationResult.qrCode!;
    final painter = QrPainter.withQr(
      qr: qrCode,
      eyeStyle: const QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: ui.Color(0xFF1B5E20),
      ),
      dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: ui.Color(0xFF000000),
      ),
    );

    final picData = await painter.toImageData(400, format: ui.ImageByteFormat.png);
    final dir = await getApplicationDocumentsDirectory();
    final qrDir = Directory(p.join(dir.path, 'qr_codes'));
    if (!await qrDir.exists()) await qrDir.create(recursive: true);

    final file = File(p.join(qrDir.path, '$cowId.png'));
    await file.writeAsBytes(picData!.buffer.asUint8List());
    return file.path;
  }

  Future<void> printOrShareEarTag({
    required String farmName,
    required String cowId,
    required String cowName,
    required String qrToken,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a6,
        build: (context) => pw.Center(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.green900, width: 3),
              borderRadius: pw.BorderRadius.circular(12),
            ),
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text(farmName,
                    style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green900)),
                pw.SizedBox(height: 10),
                pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: qrToken,
                  width: 150,
                  height: 150,
                ),
                pw.SizedBox(height: 10),
                pw.Text(cowId,
                    style: pw.TextStyle(
                        fontSize: 20, fontWeight: pw.FontWeight.bold)),
                pw.Text(cowName, style: const pw.TextStyle(fontSize: 16)),
              ],
            ),
          ),
        ),
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }
}