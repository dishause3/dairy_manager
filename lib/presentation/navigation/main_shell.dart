import 'package:flutter/material.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/cows/cow_list_screen.dart';
import '../screens/qr/qr_scanner_screen.dart';
import '../screens/milk/milk_records_screen.dart';
import '../screens/pregnancy/pregnancy_calving_screen.dart';
import '../screens/expenses/expenses_screen.dart';
import '../screens/reports/reports_screen.dart';
import '../screens/backup/backup_restore_screen.dart';
import '../screens/settings/settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  final List<Widget> _pages = const [
    DashboardScreen(),
    CowListScreen(),
    QrScannerScreen(),
    MilkRecordsScreen(),
    _MoreMenuScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.pets), label: 'My Cows'),
          NavigationDestination(icon: Icon(Icons.qr_code_scanner), label: 'Scan Cow'),
          NavigationDestination(icon: Icon(Icons.water_drop), label: 'Milk'),
          NavigationDestination(icon: Icon(Icons.menu), label: 'More'),
        ],
      ),
    );
  }
}

class _MoreMenuScreen extends StatelessWidget {
  const _MoreMenuScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.pregnant_woman, color: Color(0xFF1B5E20)),
            title: const Text('Pregnancy & Calving'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PregnancyCalvingScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long, color: Color(0xFF1B5E20)),
            title: const Text('Expenses'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.bar_chart, color: Color(0xFF1B5E20)),
            title: const Text('Reports'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_sync, color: Color(0xFF1B5E20)),
            title: const Text('Backup & Restore'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BackupRestoreScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.settings, color: Color(0xFF1B5E20)),
            title: const Text('Settings'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
    );
  }
}