import 'package:drift/drift.dart';

class Owners extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get farmerName => text().withLength(min: 1, max: 100)();
  TextColumn get mobileNumber => text().nullable()();
  TextColumn get farmName => text().withLength(min: 1, max: 120)();
  TextColumn get farmAddress => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'idx_cows_status', columns: {#status})
@TableIndex(name: 'idx_cows_name', columns: {#name})
class Cows extends Table {
  TextColumn get cowId => text()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get externalEarTag => text().nullable()();
  TextColumn get breed => text()();
  DateTimeColumn get dateOfBirth => dateTime().nullable()();
  DateTimeColumn get purchaseDate => dateTime().nullable()();
  RealColumn get purchasePrice => real().nullable()();
  TextColumn get photoPath => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('Healthy'))();
  TextColumn get notes => text().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {cowId};
}

@TableIndex(name: 'idx_qr_token', columns: {#qrToken})
class CowQrCodes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get cowId => text().references(Cows, #cowId)();
  TextColumn get qrToken => text().unique()();
  TextColumn get localImagePath => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get generatedAt => dateTime().withDefault(currentDateAndTime)();
}

@TableIndex(name: 'idx_milk_date', columns: {#recordDate})
@TableIndex(name: 'idx_milk_cow', columns: {#cowId})
class MilkRecords extends Table {
  TextColumn get recordId => text()();
  TextColumn get cowId => text().references(Cows, #cowId)();
  TextColumn get recordDate => text()();
  RealColumn get morningLitres => real().withDefault(const Constant(0.0))();
  RealColumn get eveningLitres => real().withDefault(const Constant(0.0))();
  RealColumn get totalLitres => real().withDefault(const Constant(0.0))();
  RealColumn get pricePerLitre => real().withDefault(const Constant(0.0))();
  RealColumn get totalIncome => real().withDefault(const Constant(0.0))();
  TextColumn get notes => text().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {recordId};

  @override
  List<Set<Column>> get uniqueKeys => [
        {cowId, recordDate}
      ];
}

@TableIndex(name: 'idx_preg_cow', columns: {#cowId})
class PregnancyRecords extends Table {
  TextColumn get pregnancyId => text()();
  TextColumn get cowId => text().references(Cows, #cowId)();
  DateTimeColumn get fertilizationDate => dateTime().nullable()();
  DateTimeColumn get inseminationDate => dateTime().nullable()();
  DateTimeColumn get confirmationDate => dateTime().nullable()();
  DateTimeColumn get expectedDeliveryDate => dateTime().nullable()();
  DateTimeColumn get actualDeliveryDate => dateTime().nullable()();
  TextColumn get pregnancyStatus => text().withDefault(const Constant('Inseminated'))();
  TextColumn get notes => text().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {pregnancyId};
}

class CalvingRecords extends Table {
  TextColumn get calvingId => text()();
  TextColumn get cowId => text().references(Cows, #cowId)();
  TextColumn get pregnancyId => text().nullable().references(PregnancyRecords, #pregnancyId)();
  DateTimeColumn get calvingDate => dateTime()();
  TextColumn get calfName => text().nullable()();
  TextColumn get calfGender => text()();
  TextColumn get calfHealth => text()();
  RealColumn get birthWeightKg => real().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {calvingId};
}

class MedicalRecords extends Table {
  TextColumn get medicalId => text()();
  TextColumn get cowId => text().references(Cows, #cowId)();
  DateTimeColumn get recordDate => dateTime()();
  TextColumn get diagnosis => text()();
  TextColumn get treatment => text()();
  TextColumn get vetName => text().nullable()();
  RealColumn get cost => real().withDefault(const Constant(0.0))();
  TextColumn get attachmentPath => text().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {medicalId};
}

@TableIndex(name: 'idx_exp_date', columns: {#expenseDate})
class Expenses extends Table {
  TextColumn get expenseId => text()();
  DateTimeColumn get expenseDate => dateTime()();
  TextColumn get cowId => text().nullable().references(Cows, #cowId)();
  TextColumn get category => text()();
  RealColumn get amount => real()();
  TextColumn get description => text()();
  TextColumn get receiptPhotoPath => text().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {expenseId};
}

class AppSettings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get languageCode => text().withDefault(const Constant('en'))();
  TextColumn get currencySymbol => text().withDefault(const Constant('₹'))();
  RealColumn get defaultMilkPrice => real().withDefault(const Constant(40.0))();
  BoolColumn get setupCompleted => boolean().withDefault(const Constant(false))();
  BoolColumn get autoBackupEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get notificationsEnabled => boolean().withDefault(const Constant(true))();
  TextColumn get googleAccountEmail => text().nullable()();
  TextColumn get driveFolderId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get targetTable => text()();
  TextColumn get recordKey => text()();
  TextColumn get operation => text()();
  TextColumn get status => text().withDefault(const Constant('PENDING'))();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get queuedAt => dateTime().withDefault(currentDateAndTime)();
}

class BackupHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get backupFileName => text()();
  TextColumn get driveFileId => text().nullable()();
  TextColumn get sha256Checksum => text()();
  IntColumn get schemaVersion => integer()();
  TextColumn get status => text()();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}