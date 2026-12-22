import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/report_service.dart';
import '../../providers/app_providers.dart';
import '../milk/ten_day_milk_screen.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monthMilk = ref.watch(monthMilkStreamProvider).value ?? [];
    final expenses = ref.watch(recentExpensesProvider).value ?? [];
    final cows = ref.watch(activeCowsStreamProvider).value ?? [];
    final owner = ref.watch(ownerStreamProvider).value;
    final farmName = owner?.farmName ?? 'DairyManager';

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.date_range, color: Color(0xFF1B5E20)),
            title: const Text('10-Day Milk Production & Summary'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TenDayMilkScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
            title: const Text('Export Monthly Milk Report (PDF)'),
            onTap: () => ReportService().exportMilkReportPdf(
              farmName: farmName,
              title: 'Monthly Milk Report',
              dateRange: 'Current Month',
              records: monthMilk,
              currency: '₹',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.grid_on, color: Colors.green),
            title: const Text('Export Monthly Milk Report (Excel .xlsx)'),
            onTap: () => ReportService().exportMilkReportExcel(
              farmName: farmName,
              records: monthMilk,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet, color: Color(0xFF1B5E20)),
            title: const Text('Export Financial Summary (PDF)'),
            onTap: () => ReportService().exportFinancialSummaryPdf(
              farmName: farmName,
              milkRecords: monthMilk,
              expenses: expenses,
              currency: '₹',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.pets, color: Color(0xFF1B5E20)),
            title: const Text('Export Registered Cows Report (PDF)'),
            onTap: () => ReportService().exportCowRegistryPdf(
              farmName: farmName,
              cows: cows,
            ),
          ),
        ],
      ),
    );
  }
}