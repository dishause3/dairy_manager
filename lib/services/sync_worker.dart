import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart';
import 'package:workmanager/workmanager.dart';
import '../data/database/app_database.dart';
import 'google_drive_service.dart';

const String syncTaskName = 'dairyManagerBackgroundSync';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == syncTaskName) {
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity.contains(ConnectivityResult.none)) {
        return Future.value(false);
      }

      final db = AppDatabase();
      try {
        final pending = await (db.select(db.syncQueue)
              ..where((t) => t.status.equals('PENDING')))
            .get();

        if (pending.isNotEmpty) {
          final driveService = GoogleDriveService(db);
          await driveService.performBackup();

          for (final item in pending) {
            await (db.update(db.syncQueue)..where((t) => t.id.equals(item.id)))
                .write(const SyncQueueCompanion(status: Value('SYNCED')));
          }
        }
        return Future.value(true);
      } catch (e) {
        return Future.value(false);
      } finally {
        await db.close();
      }
    }
    return Future.value(true);
  });
}