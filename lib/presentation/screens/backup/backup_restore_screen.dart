import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/app_providers.dart';

class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
  bool _busy = false;

  Future<void> _confirmAndRestore(String driveFileId, String fileName) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Safe Restore'),
        content: Text('Restore "$fileName"? A local safety backup of your current data will be created first.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restore')),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      await ref.read(googleDriveServiceProvider).restoreFromDrive(driveFileId);
      ref.invalidate(databaseProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Restore completed successfully!')),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Restore failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsStreamProvider).value;
    final history = ref.watch(backupHistoryProvider).value ?? [];
    final pendingSync = ref.watch(pendingSyncCountProvider).value ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_circle, color: Color(0xFF1B5E20)),
              title: Text(settings?.googleAccountEmail ?? 'Not Connected'),
              subtitle: Text('Pending offline changes: $pendingSync'),
              trailing: TextButton(
                onPressed: () => ref.read(googleDriveServiceProvider).signIn(),
                child: const Text('Connect'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            icon: const Icon(Icons.cloud_upload),
            label: Text(_busy ? 'Working...' : 'Backup Now to Google Drive'),
            onPressed: _busy
                ? null
                : () async {
                    setState(() => _busy = true);
                    try {
                      await ref.read(googleDriveServiceProvider).performBackup();
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
          ),
          const SizedBox(height: 20),
          const Text('Backup History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ...history.map((b) => ListTile(
                leading: Icon(b.status == 'SUCCESS' ? Icons.check_circle : Icons.error,
                    color: b.status == 'SUCCESS' ? Colors.green : Colors.red),
                title: Text(b.backupFileName),
                subtitle: Text('Schema v${b.schemaVersion} • ${b.createdAt.toLocal().toString().substring(0, 16)}'),
                trailing: b.driveFileId != null
                    ? TextButton(
                        onPressed: _busy ? null : () => _confirmAndRestore(b.driveFileId!, b.backupFileName),
                        child: const Text('Restore'),
                      )
                    : null,
              )),
        ],
      ),
    );
  }
}