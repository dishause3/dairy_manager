import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Owners,
  Cows,
  CowQrCodes,
  MilkRecords,
  PregnancyRecords,
  CalvingRecords,
  MedicalRecords,
  Expenses,
  AppSettings,
  SyncQueue,
  BackupHistory,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await into(appSettings).insertOnConflictUpdate(
            const AppSettingsCompanion(id: Value(1)),
          );
        },
        onUpgrade: (Migrator m, int from, int to) async {},
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  Future<String> generateNextCowId() async {
    final allCows = await select(cows).get();
    int maxNum = 0;
    for (final c in allCows) {
      final match = RegExp(r'^COW-(\d+)$').firstMatch(c.cowId);
      if (match != null) {
        final numVal = int.tryParse(match.group(1)!) ?? 0;
        if (numVal > maxNum) maxNum = numVal;
      }
    }
    final nextNum = maxNum + 1;
    return 'COW-${nextNum.toString().padLeft(3, '0')}';
  }

  Future<void> enqueueSync(String table, String key, String operation) async {
    await into(syncQueue).insert(
      SyncQueueCompanion.insert(
        targetTable: table,
        recordKey: key,
        operation: operation,
      ),
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'dairymanager.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}