import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../data/database/app_database.dart';

class GoogleDriveService {
  final AppDatabase db;

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveFileScope],
  );

  GoogleDriveService(this.db);

  Future<GoogleSignInAccount?> signIn() async {
    final account = await _googleSignIn.signIn();
    if (account != null) {
      await (db.update(db.appSettings)..where((t) => t.id.equals(1))).write(
        AppSettingsCompanion(googleAccountEmail: Value(account.email)),
      );
    }
    return account;
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await (db.update(db.appSettings)..where((t) => t.id.equals(1))).write(
      const AppSettingsCompanion(
        googleAccountEmail: Value(null),
        driveFolderId: Value(null),
      ),
    );
  }

  Future<drive.DriveApi?> _getDriveApi() async {
    var account = _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();
    if (account == null) return null;
    final client = await _googleSignIn.authenticatedClient();
    if (client == null) return null;
    return drive.DriveApi(client);
  }

  Future<String> _ensureDairyManagerFolder(drive.DriveApi api) async {
    final existing = await api.files.list(
      q: "name = 'DairyManager' and mimeType = 'application/vnd.google-apps.folder' and trashed = false",
      $fields: 'files(id, name)',
    );
    if (existing.files != null && existing.files!.isNotEmpty) {
      return existing.files!.first.id!;
    }
    final folder = drive.File()
      ..name = 'DairyManager'
      ..mimeType = 'application/vnd.google-apps.folder';
    final created = await api.files.create(folder);
    return created.id!;
  }

  Future<void> performBackup() async {
    final api = await _getDriveApi();
    if (api == null) throw Exception('Google account not connected.');

    final folderId = await _ensureDairyManagerFolder(api);
    final docsDir = await getApplicationDocumentsDirectory();
    final dbFile = File(p.join(docsDir.path, 'dairymanager.sqlite'));
    if (!await dbFile.exists()) throw Exception('Local database file missing.');

    final dbBytes = await dbFile.readAsBytes();
    final dbHash = sha256.convert(dbBytes).toString();

    final tempDir = await getTemporaryDirectory();
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final zipName = 'DairyManager_Backup_$timestamp.zip';
    final zipPath = p.join(tempDir.path, zipName);

    final encoder = ZipFileEncoder();
    encoder.create(zipPath);
    await encoder.addFile(dbFile, 'dairymanager.sqlite');

    for (final sub in ['qr_codes', 'cow_photos', 'receipts']) {
      final subDir = Directory(p.join(docsDir.path, sub));
      if (await subDir.exists()) {
        await encoder.addDirectory(subDir);
      }
    }

    final manifestFile = File(p.join(tempDir.path, 'manifest.json'));
    await manifestFile.writeAsString(jsonEncode({
      'schemaVersion': db.schemaVersion,
      'dbSha256': dbHash,
      'createdAt': DateTime.now().toIso8601String(),
    }));
    await encoder.addFile(manifestFile, 'manifest.json');
    encoder.close();

    final zipFile = File(zipPath);
    final driveFile = drive.File()
      ..name = zipName
      ..parents = [folderId];

    final uploaded = await api.files.create(
      driveFile,
      uploadMedia: drive.Media(zipFile.openRead(), await zipFile.length()),
    );

    await db.into(db.backupHistory).insert(
          BackupHistoryCompanion.insert(
            backupFileName: zipName,
            driveFileId: Value(uploaded.id),
            sha256Checksum: dbHash,
            schemaVersion: db.schemaVersion,
            status: 'SUCCESS',
          ),
        );
  }

  Future<void> restoreFromDrive(String driveFileId) async {
    final api = await _getDriveApi();
    if (api == null) throw Exception('Google account not connected.');

    final tempDir = await getTemporaryDirectory();
    final downloadedZip = File(p.join(tempDir.path, 'restore_candidate.zip'));

    final media = await api.files.get(
      driveFileId,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;

    final sink = downloadedZip.openWrite();
    await media.stream.pipe(sink);
    await sink.close();

    final bytes = await downloadedZip.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    final manifestEntry = archive.files.firstWhere(
      (f) => f.name == 'manifest.json',
      orElse: () => throw Exception('Invalid backup: manifest.json missing.'),
    );
    final manifest = jsonDecode(utf8.decode(manifestEntry.content as List<int>));
    final backupSchema = manifest['schemaVersion'] as int;
    if (backupSchema > db.schemaVersion) {
      throw Exception('Backup requires a newer app version (Schema v$backupSchema).');
    }

    final dbEntry = archive.files.firstWhere(
      (f) => f.name == 'dairymanager.sqlite',
      orElse: () => throw Exception('Invalid backup: database missing.'),
    );
    final extractedDbBytes = dbEntry.content as List<int>;
    final actualHash = sha256.convert(extractedDbBytes).toString();
    if (actualHash != manifest['dbSha256']) {
      throw Exception('Backup integrity check failed (checksum mismatch).');
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final currentDb = File(p.join(docsDir.path, 'dairymanager.sqlite'));
    if (await currentDb.exists()) {
      await currentDb.copy(p.join(docsDir.path, 'dairymanager_safety_backup.sqlite'));
    }

    await db.close();
    await currentDb.writeAsBytes(extractedDbBytes, flush: true);

    for (final file in archive.files) {
      if (file.isFile && file.name != 'manifest.json' && file.name != 'dairymanager.sqlite') {
        final outFile = File(p.join(docsDir.path, file.name));
        await outFile.parent.create(recursive: true);
        await outFile.writeAsBytes(file.content as List<int>);
      }
    }
  }
}