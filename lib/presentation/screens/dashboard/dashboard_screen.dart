import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../../providers/app_providers.dart';
import '../backup/backup_restore_screen.dart';
import '../cows/cow_form_screen.dart';
import '../cows/cow_profile_screen.dart';
import '../expenses/expenses_screen.dart';
import '../milk/milk_records_screen.dart';
import '../milk/ten_day_milk_screen.dart';
import '../qr/qr_scanner_screen.dart';
import '../reports/reports_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final cows = ref.watch(activeCowsStreamProvider).value ?? [];
    final todayMilk = ref.watch(todayMilkStreamProvider).value ?? [];
    final monthMilk = ref.watch(monthMilkStreamProvider).value ?? [];
    final expenses = ref.watch(recentExpensesProvider).value ?? [];
    final upcomingPreg = ref.watch(upcomingDeliveriesProvider).value ?? [];
    final backups = ref.watch(backupHistoryProvider).value ?? [];
    final pendingSync = ref.watch(pendingSyncCountProvider).value ?? 0;

    final todayStr = DateTime.now().toIso8601String().split('T').first;
    final todayExpenses = expenses
        .where((e) => e.expenseDate.toIso8601String().split('T').first == todayStr)
        .fold<double>(0, (s, e) => s + e.amount);

    final morningMilk = todayMilk.fold<double>(0, (s, r) => s + r.morningLitres);
    final eveningMilk = todayMilk.fold<double>(0, (s, r) => s + r.eveningLitres);
    final todayTotal = morningMilk + eveningMilk;
    final monthlyMilk = monthMilk.fold<double>(0, (s, r) => s + r.totalLitres);
    final monthlyIncome = monthMilk.fold<double>(0, (s, r) => s + r.totalIncome);
    final lastBackup = backups.isNotEmpty ? backups.first : null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: pendingSync > 0 ? Colors.orange.shade50 : const Color(0xFFE8F5E9),
            child: ListTile(
              leading: Icon(
                pendingSync > 0 ? Icons.sync_problem : Icons.cloud_done,
                color: pendingSync > 0 ? Colors.orange : const Color(0xFF1B5E20),
              ),
              title: Text(lastBackup != null
                  ? 'Last Backup: ${lastBackup.createdAt.toLocal().toString().substring(0, 16)}'
                  : 'No Cloud Backup Yet'),
              subtitle: Text('$pendingSync pending offline change(s)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const BackupRestoreScreen())),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.qr_code_scanner, size: 18),
                label: Text(l10n.scanCow),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QrScannerScreen())),
              ),
              ActionChip(
                avatar: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text('Add Cow'),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CowFormScreen())),
              ),
              ActionChip(
                avatar: const Icon(Icons.water_drop_outlined, size: 18),
                label: Text(l10n.milkRecords),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MilkRecordsScreen())),
              ),
              ActionChip(
                avatar: const Icon(Icons.date_range, size: 18),
                label: Text(l10n.tenDayMilkRecords),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TenDayMilkScreen())),
              ),
              ActionChip(
                avatar: const Icon(Icons.receipt_long, size: 18),
                label: Text(l10n.expenses),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesScreen())),
              ),
              ActionChip(
                avatar: const Icon(Icons.bar_chart, size: 18),
                label: Text(l10n.reports),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen())),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.6,
            children: [
              _StatCard(l10n.totalCows, '${cows.length}', Icons.pets),
              _StatCard(l10n.todaysMilk, '${todayTotal.toStringAsFixed(1)} L', Icons.local_drink),
              _StatCard('${l10n.morningMilk} / ${l10n.eveningMilk}',
                  '${morningMilk.toStringAsFixed(1)} / ${eveningMilk.toStringAsFixed(1)} L', Icons.wb_sunny),
              _StatCard(l10n.todaysExpenses, '₹${todayExpenses.toStringAsFixed(0)}', Icons.money_off),
              _StatCard(l10n.monthlyMilk, '${monthlyMilk.toStringAsFixed(1)} L', Icons.calendar_month),
              _StatCard(l10n.monthlyIncome, '₹${monthlyIncome.toStringAsFixed(0)}', Icons.currency_rupee),
            ],
          ),
          const SizedBox(height: 20),
          if (upcomingPreg.isNotEmpty) ...[
            const Text('Upcoming Delivery Dates', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ...upcomingPreg.take(3).map((p) => ListTile(
                  dense: true,
                  leading: const Icon(Icons.pregnant_woman, color: Color(0xFF1B5E20)),
                  title: Text('Cow: ${p.cowId}'),
                  subtitle: Text('Expected: ${p.expectedDeliveryDate?.toLocal().toString().split(' ').first}'),
                )),
            const SizedBox(height: 12),
          ],
          const Text('Recently Added Cows', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ...cows.reversed.take(3).map((c) => ListTile(
                dense: true,
                leading: const Icon(Icons.pets, color: Color(0xFF1B5E20)),
                title: Text('${c.name} (${c.cowId})'),
                subtitle: Text('${c.breed} • ${c.status}'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CowProfileScreen(cowId: c.cowId))),
              )),
          const SizedBox(height: 12),
          const Text('Recent Milk Records', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ...monthMilk.take(3).map((m) => ListTile(
                dense: true,
                title: Text('${m.cowId} • ${m.recordDate}'),
                trailing: Text('${m.totalLitres.toStringAsFixed(1)} L (₹${m.totalIncome.toStringAsFixed(0)})'),
              )),
          const SizedBox(height: 12),
          const Text('Recent Expenses', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ...expenses.take(3).map((e) => ListTile(
                dense: true,
                title: Text(e.category),
                subtitle: Text(e.description),
                trailing: Text('₹${e.amount.toStringAsFixed(0)}'),
              )),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  const _StatCard(this.title, this.value, this.icon);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, size: 20, color: const Color(0xFF1B5E20)),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}