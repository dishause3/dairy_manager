import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dairy_manager/data/database/app_database.dart';
import 'package:dairy_manager/data/repositories/cow_repository.dart';
import 'package:dairy_manager/data/repositories/milk_repository.dart';

void main() {
  late AppDatabase db;
  late CowRepository cowRepo;
  late MilkRepository milkRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    cowRepo = CowRepository(db);
    milkRepo = MilkRepository(db);
  });

  tearDown(() async => await db.close());

  test('Auto-generates sequential Cow IDs and QR tokens', () async {
    final c1 = await cowRepo.registerCow(name: 'Gauri', breed: 'Gir');
    final c2 = await cowRepo.registerCow(name: 'Lakshmi', breed: 'HF');

    expect(c1.cowId, 'COW-001');
    expect(c2.cowId, 'COW-002');

    final qr = await cowRepo.getActiveQrForCow('COW-001');
    expect(qr, isNotNull);
    final scanned = await cowRepo.findCowByQrScan(qr!.qrToken);
    expect(scanned?.name, 'Gauri');
  });

  test('Calculates total milk and income and blocks duplicate daily entry', () async {
    await cowRepo.registerCow(name: 'Gauri', breed: 'Gir');
    final today = DateTime(2026, 12, 21);

    await milkRepo.saveMilkRecord(
      cowId: 'COW-001',
      date: today,
      morningLitres: 8,
      eveningLitres: 7,
      pricePerLitre: 40,
    );

    final records = await db.select(db.milkRecords).get();
    expect(records.first.totalLitres, 15.0);
    expect(records.first.totalIncome, 600.0);

    expect(
      () => milkRepo.saveMilkRecord(
        cowId: 'COW-001',
        date: today,
        morningLitres: 5,
        eveningLitres: 5,
        pricePerLitre: 40,
      ),
      throwsException,
    );
  });

  test('Batch 10-day save supports partial entries, prevents silent overwrite, and computes summary', () async {
    await cowRepo.registerCow(name: 'Gauri', breed: 'Gir');
    final baseDate = DateTime(2026, 12, 12);

    final entries = List.generate(10, (i) {
      return BatchMilkEntryInput(
        date: baseDate.add(Duration(days: i)),
        morningLitres: i < 3 ? 6.0 + i : 0,
        eveningLitres: i < 3 ? 4.0 : 0,
        pricePerLitre: 40,
      );
    });

    final saved = await milkRepo.saveBatchMilkRecords(
      cowId: 'COW-001',
      entries: entries,
      overwriteExisting: false,
    );
    expect(saved, 3);

    final conflicts = await milkRepo.findExistingDatesForCow(
      cowId: 'COW-001',
      dates: [baseDate, baseDate.add(const Duration(days: 5))],
    );
    expect(conflicts, ['2026-12-12']);

    final records = await db.select(db.milkRecords).get();
    final summary = milkRepo.computeTenDaySummary(records);
    expect(summary.totalMorning, 21.0);
    expect(summary.totalEvening, 12.0);
    expect(summary.totalProduction, 33.0);
    expect(summary.highestDayDate, '2026-12-14');
    expect(summary.highestDayLitres, 12.0);
    expect(summary.totalIncome, 1320.0);
  });
}