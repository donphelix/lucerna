import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/core/device/app_folders.dart';
import 'package:lucerna/features/backup/domain/exceptions/backup_exception.dart';
import 'package:lucerna/features/backup/domain/interfaces/library_backups.dart';
import 'package:lucerna/features/backup/domain/models/backup_manifest.dart';

class FileLibraryBackups implements LibraryBackups {
  const FileLibraryBackups(this._database, this._folders, this._clock);

  static const _backupFileName = 'outgoing_backup.zip';
  static const _receivedBackupFileName = 'incoming_backup.zip';
  static const _databaseSnapshotFileName = 'database_snapshot.db';
  static const _copyDatabaseInto = 'VACUUM INTO ?';
  static const _flushWriteAheadLog = 'PRAGMA wal_checkpoint(TRUNCATE)';

  final Database _database;
  final AppFolders _folders;
  final DateTime Function() _clock;

  @override
  Future<Uint8List> create() async {
    final File backupFile = _temporaryFile(_backupFileName);
    final File manifestFile = _temporaryFile(BackupManifest.fileName);
    final File databaseSnapshot = _temporaryFile(_databaseSnapshotFileName);
    try {
      await _createTemporaryFolder();
      await _writeManifest(manifestFile);
      await _snapshotDatabase(databaseSnapshot);
      final ZipFileEncoder encoder = ZipFileEncoder()..create(backupFile.path);
      try {
        await encoder.addFile(manifestFile, BackupManifest.fileName);
        await encoder.addFile(databaseSnapshot, AppDatabase.fileName);
        for (final Directory folder in [_folders.books, _folders.rewardSong]) {
          if (await folder.exists()) {
            await encoder.addDirectory(folder);
          }
        }
      } finally {
        await encoder.close();
      }
      return await backupFile.readAsBytes();
    } finally {
      for (final File file in [backupFile, manifestFile, databaseSnapshot]) {
        await _deleteIfPresent(file);
      }
    }
  }

  @override
  Future<void> prepareRestore(Stream<List<int>> backup) async {
    final File receivedBackup = _temporaryFile(_receivedBackupFileName);
    final Directory pendingRestore = _folders.pendingRestore;
    try {
      await _createTemporaryFolder();
      await _save(backup, receivedBackup);
      await _deleteIfPresent(pendingRestore);
      await pendingRestore.create(recursive: true);
      await _unpack(receivedBackup, pendingRestore);
      await _checkUnpackedBackup(_folders.inside(pendingRestore));
    } on Exception {
      await _deleteIfPresent(pendingRestore);
      rethrow;
    } finally {
      await _deleteIfPresent(receivedBackup);
    }
  }

  Future<void> _writeManifest(File manifestFile) => manifestFile.writeAsString(
    jsonEncode(
      BackupManifest(
        schemaVersion: AppDatabase.schemaVersion,
        createdAt: _clock(),
      ).toJson(),
    ),
  );

  Future<void> _snapshotDatabase(File databaseSnapshot) async {
    await _deleteIfPresent(databaseSnapshot);
    try {
      await _database.execute(_copyDatabaseInto, [databaseSnapshot.path]);
    } on DatabaseException {
      await _database.rawQuery(_flushWriteAheadLog);
      await _folders.database.copy(databaseSnapshot.path);
    }
  }

  static Future<void> _save(Stream<List<int>> bytes, File destination) async {
    final IOSink fileSink = destination.openWrite();
    try {
      await fileSink.addStream(bytes);
    } finally {
      await fileSink.close();
    }
  }

  static Future<void> _unpack(File backupFile, Directory destination) async {
    try {
      await extractFileToDisk(
        backupFile.path,
        destination.path,
        throwOnError: true,
      );
    } on Exception {
      throw const BackupException.notABackup();
    }
  }

  static Future<void> _checkUnpackedBackup(AppFolders unpacked) async {
    final File manifestFile = File(
      path.join(unpacked.root.path, BackupManifest.fileName),
    );
    if (!await manifestFile.exists()) {
      throw const BackupException.notABackup();
    }
    final BackupManifest manifest = BackupManifest.fromJson(
      await _readJsonObject(manifestFile),
    );
    if (manifest.schemaVersion > AppDatabase.schemaVersion) {
      throw const BackupException.fromNewerApp();
    }
    if (!await unpacked.database.exists()) {
      throw const BackupException.damaged();
    }
    await manifestFile.delete();
  }

  static Future<Map<String, Object?>> _readJsonObject(File jsonFile) async {
    try {
      final Object? json = jsonDecode(await jsonFile.readAsString());
      if (json is Map<String, Object?>) {
        return json;
      }
    } on FormatException {
      throw const BackupException.notABackup();
    }
    throw const BackupException.notABackup();
  }

  Future<void> _createTemporaryFolder() =>
      _folders.temporary.create(recursive: true);

  File _temporaryFile(String fileName) =>
      File(path.join(_folders.temporary.path, fileName));

  static Future<void> _deleteIfPresent(FileSystemEntity entity) async {
    if (await entity.exists()) {
      await entity.delete(recursive: true);
    }
  }
}
