import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/device/app_folders.dart';
import 'package:lucerna/features/backup/data/services/pending_restore.dart';
import 'package:path/path.dart' as path;

void main() {
  late Directory testDirectory;
  late AppFolders folders;
  late AppFolders restored;

  void writeFile(String filePath, String text) {
    File(filePath)
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
  }

  String read(String filePath) => File(filePath).readAsStringSync();

  setUp(() async {
    testDirectory = await Directory.systemTemp.createTemp('lucerna_restore');
    folders = AppFolders(
      root: testDirectory,
      temporary: Directory(path.join(testDirectory.path, 'cache')),
    );
    restored = folders.inside(folders.pendingRestore);
    writeFile(folders.database.path, 'current database');
    writeFile(folders.databaseCompanions.first.path, 'current log');
    writeFile(path.join(folders.books.path, 'current/book.xhtml'), 'current');
    writeFile(restored.database.path, 'restored database');
    writeFile(
      path.join(restored.books.path, 'restored/book.xhtml'),
      'restored',
    );
  });

  tearDown(() => testDirectory.delete(recursive: true));

  test(
    'puts the restored library in place and keeps the old one aside',
    () async {
      expect(await PendingRestore(folders).apply(), isTrue);

      expect(read(folders.database.path), 'restored database');
      expect(folders.databaseCompanions.first.existsSync(), isFalse);
      expect(
        read(path.join(folders.books.path, 'restored/book.xhtml')),
        'restored',
      );
      expect(
        Directory(path.join(folders.books.path, 'current')).existsSync(),
        isFalse,
      );
      expect(folders.pendingRestore.existsSync(), isFalse);
      expect(folders.replacedByRestore.existsSync(), isTrue);
    },
  );

  test('brings the old library back when the restored one fails', () async {
    final PendingRestore pendingRestore = PendingRestore(folders);
    await pendingRestore.apply();

    await pendingRestore.undo();

    expect(read(folders.database.path), 'current database');
    expect(read(folders.databaseCompanions.first.path), 'current log');
    expect(
      read(path.join(folders.books.path, 'current/book.xhtml')),
      'current',
    );
    expect(folders.replacedByRestore.existsSync(), isFalse);
  });

  test('does nothing when no restore is waiting', () async {
    await folders.pendingRestore.delete(recursive: true);

    expect(await PendingRestore(folders).apply(), isFalse);
    expect(read(folders.database.path), 'current database');
  });
}
