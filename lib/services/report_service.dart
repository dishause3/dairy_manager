import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../data/database/app_database.dart';

class ReportService {
  Future<void> exportMilkReportPdf({
    required String farmName,
    required String title,
    required String dateRange,
    required List<MilkRecord> records,
    required String currency,
  }) async {
    final doc = pw.Document();
    final totalMilk = records.fold<double>(0, (sum, r) => sum + r.totalLitres);
    final totalIncome = records.fold<double>(0, (sum, r) => sum + r.totalIncome);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(farmName,
                    style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green900)),
                pw.Text(title, style: const pw.TextStyle(fontSize: 15)),
                pw.Text(
                    'Period: $dateRange | Generated: ${DateFormat('dd MMM yyyy').format(DateTime.now())}',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
              ],
            ),
          ),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Cow ID', 'Morning (L)', 'Evening (L)', 'Total (L)', 'Income ($currency)'],
            data: records
                .map((r) => [
                      r.recordDate,
                      r.cowId,
                      r.morningLitres.toStringAsFixed(1),
                      r.eveningLitres.toStringAsFixed(1),
                      r.totalLitres.toStringAsFixed(1),
                      r.totalIncome.toStringAsFixed(2),
                    ])
                .toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.green800),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Total Milk: ${totalMilk.toStringAsFixed(2)} L   |   Total Income: $currency${totalIncome.toStringAsFixed(2)}',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'DairyManager_Milk_Report.pdf'));
    await file.writeAsBytes(await doc.save());
    await Share.shareXFiles([XFile(file.path)], text: '$farmName - $title');
  }

  Future<void> exportMilkReportExcel({
    required String farmName,
    required List<MilkRecord> records,
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel['Milk Report'];

    sheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Cow ID'),
      TextCellValue('Morning (L)'),
      TextCellValue('Evening (L)'),
      TextCellValue('Total (L)'),
      TextCellValue('Price/L'),
      TextCellValue('Total Income'),
    ]);

    for (final r in records) {
      sheet.appendRow([
        TextCellValue(r.recordDate),
        TextCellValue(r.cowId),
        DoubleCellValue(r.morningLitres),
        DoubleCellValue(r.eveningLitres),
        DoubleCellValue(r.totalLitres),
        DoubleCellValue(r.pricePerLitre),
        DoubleCellValue(r.totalIncome),
      ]);
    }

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'DairyManager_Milk_Report.xlsx'));
    await file.writeAsBytes(excel.encode()!);
    await Share.shareXFiles([XFile(file.path)], text: '$farmName Milk Excel Report');
  }

  Future<void> exportFinancialSummaryPdf({
    required String farmName,
    required List<MilkRecord> milkRecords,
    required List<Expense> expenses,
    required String currency,
  }) async {
    final doc = pw.Document();
    final totalIncome = milkRecords.fold<double>(0, (s, r) => s + r.totalIncome);
    final totalExpense = expenses.fold<double>(0, (s, e) => s + e.amount);
    final net = totalIncome - totalExpense;

    doc.addPage(
      pw.MultiPage(
        build: (ctx) => [
          pw.Header(level: 0, child: pw.Text('$farmName - Income & Expense Summary')),
          pw.Text('Total Milk Income: $currency${totalIncome.toStringAsFixed(2)}'),
          pw.Text('Total Expenses: $currency${totalExpense.toStringAsFixed(2)}'),
          pw.Text('Net Profit/Loss: $currency${net.toStringAsFixed(2)}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Category', 'Cow ID', 'Description', 'Amount ($currency)'],
            data: expenses
                .map((e) => [
                      e.expenseDate.toLocal().toString().split(' ').first,
                      e.category,
                      e.cowId ?? 'Farm',
                      e.description,
                      e.amount.toStringAsFixed(2),
                    ])
                .toList(),
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'DairyManager_Financial_Report.pdf'));
    await file.writeAsBytes(await doc.save());
    await Share.shareXFiles([XFile(file.path)], text: '$farmName Financial Report');
  }

  Future<void> exportCowRegistryPdf({
    required String farmName,
    required List<Cow> cows,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (ctx) => [
          pw.Header(level: 0, child: pw.Text('$farmName - Registered Cows Report')),
          pw.TableHelper.fromTextArray(
            headers: ['Cow ID', 'Name', 'Breed', 'Status', 'Ear Tag'],
            data: cows
                .map((c) => [c.cowId, c.name, c.breed, c.status, c.externalEarTag ?? '-'])
                .toList(),
          ),
        ],
      ),
    );
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'DairyManager_Cows_Report.pdf'));
    await file.writeAsBytes(await doc.save());
    await Share.shareXFiles([XFile(file.path)], text: '$farmName Cow Registry');
  }
}