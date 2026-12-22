import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/cow_repository.dart';
import '../../data/repositories/milk_repository.dart';
import '../../data/repositories/pregnancy_repository.dart';
import '../../data/repositories/expense_repository.dart';
import '../../data/repositories/medical_repository.dart';
import '../../services/notification_service.dart';
import '../../services/google_drive_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final cowRepositoryProvider = Provider<CowRepository>((ref) {
  return CowRepository(ref.watch(databaseProvider));
});

final milkRepositoryProvider = Provider<MilkRepository>((ref) {
  return MilkRepository(ref.watch(databaseProvider));
});

final pregnancyRepositoryProvider = Provider<PregnancyRepository>((ref) {
  return PregnancyRepository(
    ref.watch(databaseProvider),
    ref.watch(notificationServiceProvider),
  );
});

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepository(ref.watch(databaseProvider));
});

final medicalRepositoryProvider = Provider<MedicalRepository>((ref) {
  return MedicalRepository(ref.watch(databaseProvider));
});

final googleDriveServiceProvider = Provider<GoogleDriveService>((ref) {
  return GoogleDriveService(ref.watch(databaseProvider));
});

final appSettingsStreamProvider = StreamProvider<AppSetting?>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.appSettings)..where((t) => t.id.equals(1)))
      .watchSingleOrNull();
});

final ownerStreamProvider = StreamProvider<Owner?>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.owners)..where((t) => t.id.equals(1)))
      .watchSingleOrNull();
});

final activeCowsStreamProvider = StreamProvider<List<Cow>>((ref) {
  return ref.watch(cowRepositoryProvider).watchAllActiveCows();
});

final todayMilkStreamProvider = StreamProvider<List<MilkRecord>>((ref) {
  return ref.watch(milkRepositoryProvider).watchTodayMilk();
});

final monthMilkStreamProvider = StreamProvider<List<MilkRecord>>((ref) {
  return ref.watch(milkRepositoryProvider).watchMonthMilk(DateTime.now());
});

final upcomingDeliveriesProvider = StreamProvider<List<PregnancyRecord>>((ref) {
  return ref.watch(pregnancyRepositoryProvider).watchUpcomingDeliveries();
});

final recentExpensesProvider = StreamProvider<List<Expense>>((ref) {
  return ref.watch(expenseRepositoryProvider).watchRecentExpenses();
});

final pendingSyncCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.syncQueue)..where((t) => t.status.equals('PENDING')))
      .watch()
      .map((rows) => rows.length);
});

final backupHistoryProvider = StreamProvider<List<BackupHistoryData>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.backupHistory)
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
      .watch();
});