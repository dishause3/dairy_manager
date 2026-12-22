import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/database/app_database.dart';
import '../../navigation/main_shell.dart';
import '../../providers/app_providers.dart';

class SetupWizardScreen extends ConsumerStatefulWidget {
  const SetupWizardScreen({super.key});

  @override
  ConsumerState<SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SetupWizardScreenState extends ConsumerState<SetupWizardScreen> {
  final PageController _pageCtrl = PageController();
  int _step = 0;

  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _farmNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  String _selectedLang = 'en';
  String? _googleEmail;
  bool _dbReady = false;

  void _next() {
    if (_step < 5) {
      setState(() => _step++);
      _pageCtrl.animateToPage(_step,
          duration: const Duration(milliseconds: 250), curve: Curves.easeInOut);
    }
  }

  Future<void> _initializeLocalDatabase() async {
    final db = ref.read(databaseProvider);
    await db.transaction(() async {
      await db.into(db.owners).insertOnConflictUpdate(
            OwnersCompanion.insert(
              id: const Value(1),
              farmerName: _nameCtrl.text.trim(),
              mobileNumber: Value(_mobileCtrl.text.trim().isEmpty ? null : _mobileCtrl.text.trim()),
              farmName: _farmNameCtrl.text.trim(),
              farmAddress: Value(_addressCtrl.text.trim().isEmpty ? null : _addressCtrl.text.trim()),
            ),
          );
      await (db.update(db.appSettings)..where((t) => t.id.equals(1))).write(
        AppSettingsCompanion(
          languageCode: Value(_selectedLang),
          setupCompleted: const Value(true),
        ),
      );
    });
    setState(() => _dbReady = true);
    _next();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: PageView(
          controller: _pageCtrl,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.agriculture, size: 100, color: Color(0xFF1B5E20)),
                  const SizedBox(height: 24),
                  const Text('DairyManager',
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  const Text(
                    'Complete offline-first dairy farm management for your cows, milk, health, and finances.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton(onPressed: _next, child: const Text('Get Started')),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: ListView(
                children: [
                  const Text('Owner Registration',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Farmer Name *', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: _mobileCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Mobile Number (Optional)', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: _farmNameCtrl, decoration: const InputDecoration(labelText: 'Farm Name *', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: _addressCtrl, decoration: const InputDecoration(labelText: 'Farm Address (Optional)', border: OutlineInputBorder())),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      if (_nameCtrl.text.trim().isEmpty || _farmNameCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Farmer Name and Farm Name are required.')),
                        );
                        return;
                      }
                      _next();
                    },
                    child: const Text('Continue'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Select Language / भाषा निवडा',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  RadioListTile<String>(
                    title: const Text('English'),
                    value: 'en',
                    groupValue: _selectedLang,
                    onChanged: (v) => setState(() => _selectedLang = v!),
                  ),
                  RadioListTile<String>(
                    title: const Text('मराठी (Marathi)'),
                    value: 'mr',
                    groupValue: _selectedLang,
                    onChanged: (v) => setState(() => _selectedLang = v!),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(onPressed: _next, child: const Text('Next')),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.cloud_upload, size: 80, color: Color(0xFF1B5E20)),
                  const SizedBox(height: 16),
                  const Text('Google Drive Backup',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(_googleEmail ?? 'Connect Google Drive to keep safe cloud backups.'),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () async {
                      final acc = await ref.read(googleDriveServiceProvider).signIn();
                      if (acc != null) setState(() => _googleEmail = acc.email);
                    },
                    child: Text(_googleEmail == null ? 'Connect Google Account' : 'Connected: $_googleEmail'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(onPressed: _next, child: const Text('Skip for now / Continue')),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.storage, size: 80, color: Color(0xFF1B5E20)),
                  const SizedBox(height: 16),
                  const Text('Initialize Local Database',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _dbReady ? null : _initializeLocalDatabase,
                    child: const Text('Create Database & Finish'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle, size: 96, color: Colors.green),
                  const SizedBox(height: 16),
                  const Text('Setup Complete!',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const MainShell()),
                    ),
                    child: const Text('Open Dashboard'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}