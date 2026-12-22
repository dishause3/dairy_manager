import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../database/app_database.dart';

class TenDaySummary {
  final double totalMorning;
  final double totalEvening;
  final double totalProduction;
  final double averageDaily;
  final String? highestDayDate;
  final double highestDayLitres;
  final double totalIncome;

  const TenDaySummary({
    required this.totalMorning,
    required this.totalEvening,
    required this.totalProduction,
    required this.averageDaily,
    required this.highestDayDate,
    required this.highestDayLitres,
    required this.totalIncome,
  });
}

class BatchMilkEntryInput {
  final DateTime date;
  final double morningLitres;
  final double eveningLitres;
  final double pricePerLitre;
  final String? notes;

  const BatchMilkEntryInput({
    required this.date,
    required this.morningLitres,
    required this.eveningLitres,
    required this.pricePerLitre,
    this.notes,
  });

  bool get hasData => morningLitres > 0 || eveningLitres > 0;
}

class MilkRecordWithCow {
  final MilkRecord record;
  final String cowName;

  const MilkRecordWithCow({required this.record, required this.cowName});
}

class MilkRepository {
  final AppDatabase db;
  final _uuid = const Uuid();

  MilkRepository(this.db);

  String formatDateKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  Future<void> saveMilkRecord({
    required String cowId,
    required DateTime date,
    required double morningLitres,
    required double eveningLitres,
    required double pricePerLitre,
    String? notes,
    String? existingRecordId,
  }) async {
    final dateKey = formatDateKey(date);
    final total = morningLitres + eveningLitres;
    final income = total * pricePerLitre;

    await db.transaction(() async {
      if (existingRecordId == null) {
        final existing = await (db.select(db.milkRecords)
              ..where((t) =>
                  t.cowId.equals(cowId) &
                  t.recordDate.equals(dateKey) &
                  t.isDeleted.equals(false)))
            .getSingleOrNull();
        if (existing != null) {
          throw Exception(
              'Milk record already exists for $cowId on $dateKey. Please edit the existing record.');
        }
      }

      final id = existingRecordId ?? _uuid.v4();
      await db.into(db.milkRecords).insertOnConflictUpdate(
            MilkRecordsCompanion.insert(
              recordId: id,
              cowId: cowId,
              recordDate: dateKey,
              morningLitres: Value(morningLitres),
              eveningLitres: Value(eveningLitres),
              totalLitres: Value(total),
              pricePerLitre: Value(pricePerLitre),
              totalIncome: Value(income),
              notes: Value(notes),
              updatedAt: Value(DateTime.now()),
            ),
          );
      await db.enqueueSync('milk_records', id, 'UPSERT');
    });
  }

  Stream<List<MilkRecord>> watchTodayMilk() {
    final today = formatDateKey(DateTime.now());
    return (db.select(db.milkRecords)
          ..where((t) => t.recordDate.equals(today) & t.isDeleted.equals(false)))
        .watch();
  }

  Stream<List<MilkRecord>> watchMonthMilk(DateTime month) {
    final prefix = DateFormat('yyyy-MM').format(month);
    return (db.select(db.milkRecords)
          ..where((t) =>
              t.recordDate.like('$prefix%') & t.isDeleted.equals(false)))
        .watch();
  }

  Future<void> softDeleteRecord(String recordId) async {
    await (db.update(db.milkRecords)..where((t) => t.recordId.equals(recordId)))
        .write(MilkRecordsCompanion(
      isDeleted: const Value(true),
      updatedAt: Value(DateTime.now()),
    ));
    await db.enqueueSync('milk_records', recordId, 'DELETE');
  }

  Stream<List<MilkRecordWithCow>> watchTenDayRecords({
    required DateTime startDate,
    required DateTime endDate,
    String? cowId,
  }) {
    final startKey = formatDateKey(startDate);
    final endKey = formatDateKey(endDate);

    final query = db.select(db.milkRecords).join([
      innerJoin(db.cows, db.cows.cowId.equalsExp(db.milkRecords.cowId)),
    ])
      ..where(
        db.milkRecords.isDeleted.equals(false) &
            db.milkRecords.recordDate.isBiggerOrEqualValue(startKey) &
            db.milkRecords.recordDate.isSmallerOrEqualValue(endKey) &
            (cowId != null
                ? db.milkRecords.cowId.equals(cowId)
                : const Constant(true)),
      )
      ..orderBy([
        OrderingTerm.desc(db.milkRecords.recordDate),
        OrderingTerm.asc(db.milkRecords.cowId),
      ]);

    return query.watch().map((rows) {
      return rows.map((row) {
        return MilkRecordWithCow(
          record: row.readTable(db.milkRecords),
          cowName: row.readTable(db.cows).name,
        );
      }).toList();
    });
  }

  TenDaySummary computeTenDaySummary(List<MilkRecord> records) {
    if (records.isEmpty) {
      return const TenDaySummary(
        totalMorning: 0,
        totalEvening: 0,
        totalProduction: 0,
        averageDaily: 0,
        highestDayDate: null,
        highestDayLitres: 0,
        totalIncome: 0,
      );
    }

    double totalMorning = 0;
    double totalEvening = 0;
    double totalIncome = 0;
    final Map<String, double> dailyTotals = {};

    for (final r in records) {
      totalMorning += r.morningLitres;
      totalEvening += r.eveningLitres;
      totalIncome += r.totalIncome;
      dailyTotals[r.recordDate] =
          (dailyTotals[r.recordDate] ?? 0) + r.totalLitres;
    }

    String? highestDate;
    double highestLitres = 0;
    dailyTotals.forEach((date, litres) {
      if (litres > highestLitres) {
        highestLitres = litres;
        highestDate = date;
      }
    });

    final totalProduction = totalMorning + totalEvening;
    final activeDays = dailyTotals.length;

    return TenDaySummary(
      totalMorning: totalMorning,
      totalEvening: totalEvening,
      totalProduction: totalProduction,
      averageDaily: activeDays > 0 ? totalProduction / activeDays : 0,
      highestDayDate: highestDate,
      highestDayLitres: highestLitres,
      totalIncome: totalIncome,
    );
  }

  Future<List<String>> findExistingDatesForCow({
    required String cowId,
    required List<DateTime> dates,
  }) async {
    final dateKeys = dates.map(formatDateKey).toList();
    final existing = await (db.select(db.milkRecords)
          ..where((t) =>
              t.cowId.equals(cowId) &
              t.recordDate.isIn(dateKeys) &
              t.isDeleted.equals(false)))
        .get();
    return existing.map((e) => e.recordDate).toList();
  }

  Future<int> saveBatchMilkRecords({
    required String cowId,
    required List<BatchMilkEntryInput> entries,
    required bool overwriteExisting,
  }) async {
    final nonEmpty = entries.where((e) => e.hasData).toList();
    if (nonEmpty.isEmpty) return 0;

    int savedCount = 0;

    await db.transaction(() async {
      for (final entry in nonEmpty) {
        final dateKey = formatDateKey(entry.date);
        final existing = await (db.select(db.milkRecords)
              ..where((t) =>
                  t.cowId.equals(cowId) &
                  t.recordDate.equals(dateKey) &
                  t.isDeleted.equals(false)))
            .getSingleOrNull();

        if (existing != null && !overwriteExisting) {
          continue;
        }

        final id = existing?.recordId ?? _uuid.v4();
        final total = entry.morningLitres + entry.eveningLitres;
        final income = total * entry.pricePerLitre;

        await db.into(db.milkRecords).insertOnConflictUpdate(
              MilkRecordsCompanion.insert(
                recordId: id,
                cowId: cowId,
                recordDate: dateKey,
                morningLitres: Value(entry.morningLitres),
                eveningLitres: Value(entry.eveningLitres),
                totalLitres: Value(total),
                pricePerLitre: Value(entry.pricePerLitre),
                totalIncome: Value(income),
                notes: Value(entry.notes),
                isDeleted: const Value(false),
                updatedAt: Value(DateTime.now()),
              ),
            );
        await db.enqueueSync('milk_records', id, 'UPSERT');
        savedCount++;
      }
    });

    return savedCount;
  }
}