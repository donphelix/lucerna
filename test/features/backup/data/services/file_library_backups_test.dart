import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/core/device/app_folders.dart';
import 'package:lucerna/features/backup/data/services/file_library_backups.dart';
import 'package:lucerna/features/backup/data/services/pending_restore.dart';
import 'package:lucerna/features/backup/domain/exceptions/backup_exception.dart';
import 'package:lucerna/features/backup/domain/models/backup_manifest.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  final DateTime backupDay = DateTime(2026, 12, 8, 7);
  late Directory testDirectory;
  late AppFolders phone;
  late AppFolders dev;
  late Database phoneDatabase;
  late Database devDatabase;

  AppFolders foldersNamed(String name) {
    final AppFolders folders = AppFolders(
      root: Directory(path.join(testDirectory.path, name)),
      temporary: Directory(path.join(testDirectory.path, '${name}_cache')),
    );
    folders.root.createSync(recursive: true);
    folders.temporary.createSync(recursive: true);

    return folders;
  }

  Future<Database> openLibrary(AppFolders folders) =>
      AppDatabase.open(databaseFactoryFfi, folders.database.path);

  Future<void> addBook(Database database, String bookId) =>
      database.insert('books', {
        'id': bookId,
        'title': 'Title of $bookId',
        'author': 'Author of $bookId',
        'format': 'epub',
        'cover': 'cover.png',
        'added_at': 0,
      });

  void writeFile(Directory folder, String relativePath, String text) {
    File(path.join(folder.path, relativePath))
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
  }

  Future<List<String>> bookIdsIn(Database database) async => [
    for (final Map<String, Object?> row in await database.query('books'))
      row['id']! as String,
  ];

  Matcher throwsBackupException(BackupException expected) => throwsA(
    isA<BackupException>().having(
      (failure) => failure.message,
      'message',
      expected.message,
    ),
  );

  Uint8List zipOf(Map<String, List<int>> entries) {
    final Archive archive = Archive();
    for (final MapEntry<String, List<int>> entry in entries.entries) {
      archive.addFile(ArchiveFile.bytes(entry.key, entry.value));
    }

    return ZipEncoder().encodeBytes(archive);
  }

  setUp(() async {
    testDirectory = await Directory.systemTemp.createTemp('lucerna_backup');
    phone = foldersNamed('phone');
    dev = foldersNamed('dev');
    phoneDatabase = await openLibrary(phone);
    devDatabase = await openLibrary(dev);
    await addBook(phoneDatabase, 'walden');
    await phoneDatabase.insert('locators', {
      'book_id': 'walden',
      'chapter': 3,
      'progression': 0.5,
      'total': 0.48,
      'updated_at': 0,
    });
    writeFile(phone.books, 'walden/chapter.xhtml', 'Economy');
    writeFile(phone.rewardSong, 'Morning.mp3', 'song');
    await addBook(devDatabase, 'test-book');
    writeFile(dev.books, 'test-book/chapter.xhtml', 'Test');
  });

  tearDown(() async {
    await phoneDatabase.close();
    if (devDatabase.isOpen) {
      await devDatabase.close();
    }
    await testDirectory.delete(recursive: true);
  });

  test('backs up and restores when the temporary folder is missing', () async {
    await phone.temporary.delete(recursive: true);
    await dev.temporary.delete(recursive: true);

    final Uint8List backup = await FileLibraryBackups(
      phoneDatabase,
      phone,
      () => backupDay,
    ).create();
    await FileLibraryBackups(
      devDatabase,
      dev,
      () => backupDay,
    ).prepareRestore(Stream<Uint8List>.value(backup));

    expect(await dev.pendingRestore.exists(), isTrue);
  });

  test(
    'moves books, progress and the reward song into another library',
    () async {
      final Uint8List backup = await FileLibraryBackups(
        phoneDatabase,
        phone,
        () => backupDay,
      ).create();

      await FileLibraryBackups(
        devDatabase,
        dev,
        () => backupDay,
      ).prepareRestore(Stream<Uint8List>.value(backup));
      await devDatabase.close();
      final PendingRestore pendingRestore = PendingRestore(dev);
      final bool isRestored = await pendingRestore.apply();
      devDatabase = await openLibrary(dev);
      await pendingRestore.discardReplaced();

      expect(isRestored, isTrue);
      expect(await bookIdsIn(devDatabase), ['walden']);
      expect((await devDatabase.query('locators')).single['total'], 0.48);
      expect(
        File(path.join(dev.books.path, 'walden/chapter.xhtml'))
            .readAsStringSync(),
        'Economy',
      );
      expect(
        Directory(path.join(dev.books.path, 'test-book')).existsSync(),
        isFalse,
      );
      expect(
        File(path.join(dev.rewardSong.path, 'Morning.mp3')).existsSync(),
        isTrue,
      );
      expect(dev.pendingRestore.existsSync(), isFalse);
      expect(dev.replacedByRestore.existsSync(), isFalse);
      expect(phone.temporary.listSync(), isEmpty);
    },
  );

  test('refuses a file that is not a backup and keeps nothing of it', () async {
    final FileLibraryBackups devBackups = FileLibraryBackups(
      devDatabase,
      dev,
      () => backupDay,
    );

    await expectLater(
      devBackups.prepareRestore(
        Stream.value(utf8.encode('a song, not a backup')),
      ),
      throwsBackupException(const BackupException.notABackup()),
    );
    await expectLater(
      devBackups.prepareRestore(
        Stream.value(zipOf({'chapter.xhtml': utf8.encode('Economy')})),
      ),
      throwsBackupException(const BackupException.notABackup()),
    );
    expect(dev.pendingRestore.existsSync(), isFalse);
    expect(await PendingRestore(dev).apply(), isFalse);
  });

  test('refuses a backup from a newer Lucerna', () async {
    final Uint8List backupFromNewerApp = zipOf({
      BackupManifest.fileName: utf8.encode(
        jsonEncode(
          BackupManifest(
            schemaVersion: AppDatabase.schemaVersion + 1,
            createdAt: backupDay,
          ).toJson(),
        ),
      ),
      AppDatabase.fileName: utf8.encode('database'),
    });

    await expectLater(
      FileLibraryBackups(
        devDatabase,
        dev,
        () => backupDay,
      ).prepareRestore(Stream.value(backupFromNewerApp)),
      throwsBackupException(const BackupException.fromNewerApp()),
    );
    expect(dev.pendingRestore.existsSync(), isFalse);
  });

  test('refuses a backup without its database', () async {
    final Uint8List backupWithoutDatabase = zipOf({
      BackupManifest.fileName: utf8.encode(
        jsonEncode(
          BackupManifest(
            schemaVersion: AppDatabase.schemaVersion,
            createdAt: backupDay,
          ).toJson(),
        ),
      ),
    });

    await expectLater(
      FileLibraryBackups(
        devDatabase,
        dev,
        () => backupDay,
      ).prepareRestore(Stream.value(backupWithoutDatabase)),
      throwsBackupException(const BackupException.damaged()),
    );
  });
}
