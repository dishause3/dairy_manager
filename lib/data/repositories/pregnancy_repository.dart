import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../database/app_database.dart';
import '../../services/notification_service.dart';

class PregnancyRepository {
  final AppDatabase db;
  final NotificationService notifications;
  final _uuid = const Uuid();

  PregnancyRepository(this.db, this.notifications);

  Future<void> addOrUpdatePregnancy({
    String? pregnancyId,
    required String cowId,
    DateTime? fertilizationDate,
    DateTime? inseminationDate,
    DateTime? confirmationDate,
    DateTime? expectedDeliveryDate,
    DateTime? actualDeliveryDate,
    required String status,
    String? notes,
  }) async {
    final id = pregnancyId ?? _uuid.v4();

    await db.transaction(() async {
      await db.into(db.pregnancyRecords).insertOnConflictUpdate(
            PregnancyRecordsCompanion.insert(
              pregnancyId: id,
              cowId: cowId,
              fertilizationDate: Value(fertilizationDate),
              inseminationDate: Value(inseminationDate),
              confirmationDate: Value(confirmationDate),
              expectedDeliveryDate: Value(expectedDeliveryDate),
              actualDeliveryDate: Value(actualDeliveryDate),
              pregnancyStatus: Value(status),
              notes: Value(notes),
              updatedAt: Value(DateTime.now()),
            ),
          );

      if (status == 'Confirmed' && expectedDeliveryDate != null) {
        await (db.update(db.cows)..where((t) => t.cowId.equals(cowId)))
            .write(const CowsCompanion(status: Value('Pregnant')));

        final notifyDate = expectedDeliveryDate.subtract(const Duration(days: 7));
        if (notifyDate.isAfter(DateTime.now())) {
          await notifications.scheduleDeliveryReminder(
            id: id.hashCode,
            cowId: cowId,
            scheduledDate: notifyDate,
            expectedDate: expectedDeliveryDate,
          );
        }
      }
      await db.enqueueSync('pregnancy_records', id, 'UPSERT');
    });
  }

  Future<void> recordCalving({
    required String cowId,
    String? pregnancyId,
    required DateTime calvingDate,
    String? calfName,
    required String calfGender,
    required String calfHealth,
    double? birthWeightKg,
    String? notes,
  }) async {
    final calvingId = _uuid.v4();
    await db.transaction(() async {
      await db.into(db.calvingRecords).insert(
            CalvingRecordsCompanion.insert(
              calvingId: calvingId,
              cowId: cowId,
              pregnancyId: Value(pregnancyId),
              calvingDate: calvingDate,
              calfName: Value(calfName),
              calfGender: calfGender,
              calfHealth: calfHealth,
              birthWeightKg: Value(birthWeightKg),
              notes: Value(notes),
            ),
          );

      if (pregnancyId != null) {
        await (db.update(db.pregnancyRecords)
              ..where((t) => t.pregnancyId.equals(pregnancyId)))
            .write(PregnancyRecordsCompanion(
          actualDeliveryDate: Value(calvingDate),
          pregnancyStatus: const Value('Delivered'),
          updatedAt: Value(DateTime.now()),
        ));
      }

      await (db.update(db.cows)..where((t) => t.cowId.equals(cowId)))
          .write(const CowsCompanion(status: Value('Healthy')));

      await db.enqueueSync('calving_records', calvingId, 'UPSERT');
    });
  }

  Stream<List<PregnancyRecord>> watchUpcomingDeliveries() {
    return (db.select(db.pregnancyRecords)
          ..where((t) =>
              t.pregnancyStatus.equals('Confirmed') &
              t.expectedDeliveryDate.isNotNull() &
              t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.expectedDeliveryDate)]))
        .watch();
  }
}