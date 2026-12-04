import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database database;

  setUp(() async {
    database = await AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath);
  });

  tearDown(() => database.close());

  Future<void> insertBook(String bookId) => database.insert('books', {
    'id': bookId,
    'title': 'Walden',
    'author': 'Henry David Thoreau',
    'format': 'epub',
    'added_at': 0,
  });

  test('creates every table', () async {
    final tables = await database.query(
      'sqlite_master',
      columns: ['name'],
      where: 'type = ?',
      whereArgs: ['table'],
    );

    expect(
      tables.map((table) => table['name']),
      containsAll([
        'books',
        'locators',
        'sessions',
        'settings',
        'streak_milestones',
      ]),
    );
  });

  test(
    'deletes a book\'s locator with the book but keeps its sessions',
    () async {
      await insertBook('walden');
      await database.insert('locators', {
        'book_id': 'walden',
        'chapter': 3,
        'progression': 0.5,
        'total': 0.2,
        'updated_at': 0,
      });
      await database.insert('sessions', {
        'book_id': 'walden',
        'started_at': 0,
        'ended_at': 60000,
      });

      await database.delete('books', where: 'id = ?', whereArgs: ['walden']);

      expect(await database.query('locators'), isEmpty);
      expect(await database.query('sessions'), hasLength(1));
    },
  );

  test('rejects a locator for a book that does not exist', () async {
    final insertOrphanLocator = database.insert('locators', {
      'book_id': 'missing',
      'chapter': 0,
      'progression': 0,
      'total': 0,
      'updated_at': 0,
    });

    await expectLater(insertOrphanLocator, throwsA(isA<DatabaseException>()));
  });

  test('keeps earlier reading and counts it as read when upgrading', () async {
    final upgradeDirectory = await Directory.systemTemp.createTemp(
      'lucerna_upgrade_',
    );
    final databasePath = '${upgradeDirectory.path}/lucerna.db';
    final versionOneDatabase = await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (versionOne, _) async {
          await versionOne.execute('''
            CREATE TABLE books (
              id TEXT PRIMARY KEY, title TEXT NOT NULL, author TEXT NOT NULL,
              format TEXT NOT NULL, cover TEXT, added_at INTEGER NOT NULL
            )''');
          await versionOne.execute('''
            CREATE TABLE locators (
              book_id TEXT PRIMARY KEY REFERENCES books(id) ON DELETE CASCADE,
              chapter INTEGER NOT NULL, progression REAL NOT NULL,
              total REAL NOT NULL, updated_at INTEGER NOT NULL
            )''');
          await versionOne.execute('''
            CREATE TABLE sessions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              book_id TEXT NOT NULL,
              started_at INTEGER NOT NULL,
              ended_at INTEGER NOT NULL
            )''');
        },
      ),
    );
    await versionOneDatabase.insert('books', {
      'id': 'walden',
      'title': 'Walden',
      'author': 'Henry David Thoreau',
      'format': 'epub',
      'added_at': 0,
    });
    await versionOneDatabase.insert('locators', {
      'book_id': 'walden',
      'chapter': 4,
      'progression': 0.5,
      'total': 0.3,
      'updated_at': 90000,
    });
    await versionOneDatabase.insert('sessions', {
      'book_id': 'walden',
      'started_at': 60000,
      'ended_at': 120000,
    });
    await versionOneDatabase.close();

    final upgradedDatabase = await AppDatabase.open(
      databaseFactoryFfi,
      databasePath,
    );
    final sessions = await upgradedDatabase.query('sessions', orderBy: 'id');
    final upgradedBook = (await upgradedDatabase.query('books')).single;
    final streakMilestones = await upgradedDatabase.query('streak_milestones');
    await upgradedDatabase.close();
    await upgradeDirectory.delete(recursive: true);

    expect(sessions, hasLength(2));
    expect(sessions.first['ended_at'], 120000);
    expect(sessions.first['start_progress'], isNull);
    expect(sessions.last, containsPair('start_progress', 0.0));
    expect(sessions.last, containsPair('end_progress', 0.3));
    expect(sessions.last['ended_at'], sessions.last['started_at']);
    expect(upgradedBook['is_favourite'], 0);
    expect(upgradedBook['finished_at'], isNull);
    expect(upgradedBook['set_aside_at'], isNull);
    expect(streakMilestones, isEmpty);
  });
}
