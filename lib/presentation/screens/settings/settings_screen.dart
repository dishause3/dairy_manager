import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/database/app_database.dart';
import '../../providers/app_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _editOwnerDialog(BuildContext context, AppDatabase db, Owner? owner) async {
    final nameCtrl = TextEditingController(text: owner?.farmerName ?? '');
    final farmCtrl = TextEditingController(text: owner?.farmName ?? '');
    final phoneCtrl = TextEditingController(text: owner?.mobileNumber ?? '');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Owner & Farm Info'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Farmer Name')),
            TextField(controller: farmCtrl, decoration: const InputDecoration(labelText: 'Farm Name')),
            TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Mobile Number')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await db.into(db.owners).insertOnConflictUpdate(
                    OwnersCompanion.insert(
                      id: const Value(1),
                      farmerName: nameCtrl.text.trim(),
                      farmName: farmCtrl.text.trim(),
                      mobileNumber: Value(phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim()),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsStreamProvider).value;
    final owner = ref.watch(ownerStreamProvider).value;
    final db = ref.read(databaseProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('Language / भाषा'),
            subtitle: Text(settings?.languageCode == 'mr' ? 'मराठी' : 'English'),
            trailing: DropdownButton<String>(
              value: settings?.languageCode ?? 'en',
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'mr', child: Text('मराठी')),
              ],
              onChanged: (lang) async {
                if (lang == null) return;
                await (db.update(db.appSettings)..where((t) => t.id.equals(1)))
                    .write(AppSettingsCompanion(languageCode: Value(lang)));
              },
            ),
          ),
          ListTile(
            title: const Text('Owner & Farm'),
            subtitle: Text('${owner?.farmerName ?? ""} • ${owner?.farmName ?? ""}'),
            trailing: const Icon(Icons.edit),
            onTap: () => _editOwnerDialog(context, db, owner),
          ),
          SwitchListTile(
            title: const Text('Auto Cloud Backup'),
            value: settings?.autoBackupEnabled ?? true,
            onChanged: (val) => (db.update(db.appSettings)..where((t) => t.id.equals(1)))
                .write(AppSettingsCompanion(autoBackupEnabled: Value(val))),
          ),
          SwitchListTile(
            title: const Text('Delivery Reminder Notifications'),
            value: settings?.notificationsEnabled ?? true,
            onChanged: (val) => (db.update(db.appSettings)..where((t) => t.id.equals(1)))
                .write(AppSettingsCompanion(notificationsEnabled: Value(val))),
          ),
          ListTile(
            title: const Text('Currency'),
            subtitle: Text(settings?.currencySymbol ?? '₹'),
          ),
          ListTile(
            title: const Text('Database Information'),
            subtitle: Text('SQLite Schema v${db.schemaVersion} (Offline-First)'),
          ),
          const ListTile(
            title: Text('About DairyManager'),
            subtitle: Text('v1.0.0 • Single-Owner Offline Dairy Farm Manager'),
          ),
        ],
      ),
    );
  }
}