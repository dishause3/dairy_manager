import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../database/app_database.dart';

class MedicalRepository {
  final AppDatabase db;
  final _uuid = const Uuid();

  MedicalRepository(this.db);

  Future<void> addMedicalRecord({
    required String cowId,
    required DateTime date,
    required String diagnosis,
    required String treatment,
    String? vetName,
    double cost = 0.0,
    String? notes,
  }) async {
    final id = _uuid.v4();
    await db.transaction(() async {
      await db.into(db.medicalRecords).insert(
            MedicalRecordsCompanion.insert(
              medicalId: id,
              cowId: cowId,
              recordDate: date,
              diagnosis: diagnosis.trim(),
              treatment: treatment.trim(),
              vetName: Value(vetName?.trim()),
              cost: Value(cost),
              notes: Value(notes?.trim()),
            ),
          );
      await db.enqueueSync('medical_records', id, 'UPSERT');
    });
  }

  Stream<List<MedicalRecord>> watchCowMedicalHistory(String cowId) {
    return (db.select(db.medicalRecords)
          ..where((t) => t.cowId.equals(cowId) & t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.recordDate)]))
        .watch();
  }
}