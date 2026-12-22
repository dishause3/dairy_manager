import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../database/app_database.dart';

class CowRepository {
  final AppDatabase db;
  final _uuid = const Uuid();

  CowRepository(this.db);

  Stream<List<Cow>> watchAllActiveCows() {
    return (db.select(db.cows)
          ..where((t) => t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.cowId)]))
        .watch();
  }

  Future<Cow?> getCowById(String cowId) {
    return (db.select(db.cows)..where((t) => t.cowId.equals(cowId)))
        .getSingleOrNull();
  }

  Future<Cow> registerCow({
    required String name,
    required String breed,
    String? externalEarTag,
    DateTime? dateOfBirth,
    DateTime? purchaseDate,
    double? purchasePrice,
    String? photoPath,
    String status = 'Healthy',
    String? notes,
  }) async {
    return await db.transaction(() async {
      final newCowId = await db.generateNextCowId();
      final now = DateTime.now();

      final companion = CowsCompanion.insert(
        cowId: newCowId,
        name: name.trim(),
        externalEarTag: Value(externalEarTag?.trim()),
        breed: breed.trim(),
        dateOfBirth: Value(dateOfBirth),
        purchaseDate: Value(purchaseDate),
        purchasePrice: Value(purchasePrice),
        photoPath: Value(photoPath),
        status: Value(status),
        notes: Value(notes),
        createdAt: Value(now),
        updatedAt: Value(now),
      );
      await db.into(db.cows).insert(companion);

      final qrToken = 'DM:$newCowId:${_uuid.v4().substring(0, 8)}';
      await db.into(db.cowQrCodes).insert(
            CowQrCodesCompanion.insert(
              cowId: newCowId,
              qrToken: qrToken,
            ),
          );

      await db.enqueueSync('cows', newCowId, 'UPSERT');
      return (await getCowById(newCowId))!;
    });
  }

  Future<void> updateCow(CowsCompanion updatedCow) async {
    await db.transaction(() async {
      await (db.update(db.cows)
            ..where((t) => t.cowId.equals(updatedCow.cowId.value)))
          .write(updatedCow.copyWith(updatedAt: Value(DateTime.now())));
      await db.enqueueSync('cows', updatedCow.cowId.value, 'UPSERT');
    });
  }

  Future<String> regenerateQrCode(String cowId) async {
    return await db.transaction(() async {
      await (db.update(db.cowQrCodes)..where((t) => t.cowId.equals(cowId)))
          .write(const CowQrCodesCompanion(isActive: Value(false)));

      final newToken = 'DM:$cowId:${_uuid.v4().substring(0, 8)}';
      await db.into(db.cowQrCodes).insert(
            CowQrCodesCompanion.insert(
              cowId: cowId,
              qrToken: newToken,
            ),
          );
      await db.enqueueSync('cow_qr_codes', cowId, 'UPSERT');
      return newToken;
    });
  }

  Future<Cow?> findCowByQrScan(String rawScan) async {
    final qrRecord = await (db.select(db.cowQrCodes)
          ..where((t) => t.qrToken.equals(rawScan) & t.isActive.equals(true)))
        .getSingleOrNull();

    if (qrRecord != null) {
      return getCowById(qrRecord.cowId);
    }

    if (RegExp(r'^COW-\d+$').hasMatch(rawScan.trim())) {
      return getCowById(rawScan.trim());
    }
    return null;
  }

  Future<CowQrCode?> getActiveQrForCow(String cowId) {
    return (db.select(db.cowQrCodes)
          ..where((t) => t.cowId.equals(cowId) & t.isActive.equals(true)))
        .getSingleOrNull();
  }
}