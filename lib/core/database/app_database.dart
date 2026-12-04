import 'package:sqflite/sqflite.dart';

abstract final class AppDatabase {
  static const fileName = 'lucerna.db';
  static const schemaVersion = 5;

  static const _enableForeignKeys = 'PRAGMA foreign_keys = ON';

  static const _createBooksTable = '''
    CREATE TABLE books (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      author TEXT NOT NULL,
      format TEXT NOT NULL,
      cover TEXT,
      added_at INTEGER NOT NULL,
      is_favourite INTEGER NOT NULL DEFAULT 0,
      finished_at INTEGER,
      set_aside_at INTEGER
    )''';

  static const _createLocatorsTable = '''
    CREATE TABLE locators (
      book_id TEXT PRIMARY KEY REFERENCES books(id) ON DELETE CASCADE,
      chapter INTEGER NOT NULL,
      progression REAL NOT NULL,
      total REAL NOT NULL,
      updated_at INTEGER NOT NULL
    )''';

  static const _createSessionsTableThatOutlivesDeletedBooks = '''
    CREATE TABLE sessions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      book_id TEXT NOT NULL,
      started_at INTEGER NOT NULL,
      ended_at INTEGER NOT NULL,
      start_progress REAL,
      end_progress REAL
    )''';

  static const _createSessionsStartedAtIndex =
      'CREATE INDEX sessions_started_at ON sessions(started_at)';

  static const _createStreakMilestonesTable = '''
    CREATE TABLE streak_milestones (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      days INTEGER NOT NULL,
      reached_on INTEGER NOT NULL,
      is_seen INTEGER NOT NULL DEFAULT 0
    )''';

  static const _createSettingsTable =
      'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)';

  static const _schemaStatements = [
    _createBooksTable,
    _createLocatorsTable,
    _createSessionsTableThatOutlivesDeletedBooks,
    _createSessionsStartedAtIndex,
    _createSettingsTable,
    _createStreakMilestonesTable,
  ];

  static const _sessionProgressVersion = 2;
  static const _earlierReadingCountsAsReadVersion = 3;

  static const _bookShelvesVersion = 4;
  static const _streakMilestonesVersion = 5;

  static const _addBookShelvesStatements = [
    'ALTER TABLE books ADD COLUMN is_favourite INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE books ADD COLUMN finished_at INTEGER',
    'ALTER TABLE books ADD COLUMN set_aside_at INTEGER',
  ];

  static const _countEarlierReadingAsRead = '''
    INSERT INTO sessions
      (book_id, started_at, ended_at, start_progress, end_progress)
    SELECT book_id, 0, 0, 0, total FROM locators''';

  static const _addSessionProgressStatements = [
    'ALTER TABLE sessions ADD COLUMN start_progress REAL',
    'ALTER TABLE sessions ADD COLUMN end_progress REAL',
  ];

  static Future<Database> open(
    DatabaseFactory databaseFactory,
    String databasePath,
  ) => databaseFactory.openDatabase(
    databasePath,
    options: OpenDatabaseOptions(
      version: schemaVersion,
      onConfigure: _configure,
      onCreate: _createSchema,
      onUpgrade: _upgradeSchema,
    ),
  );

  static Future<void> _configure(Database database) =>
      database.execute(_enableForeignKeys);

  static Future<void> _createSchema(Database database, int version) async {
    final batch = database.batch();
    for (final statement in _schemaStatements) {
      batch.execute(statement);
    }
    await batch.commit(noResult: true);
  }

  static Future<void> _upgradeSchema(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < _sessionProgressVersion) {
      final batch = database.batch();
      for (final statement in _addSessionProgressStatements) {
        batch.execute(statement);
      }
      await batch.commit(noResult: true);
    }
    if (oldVersion < _earlierReadingCountsAsReadVersion) {
      await database.execute(_countEarlierReadingAsRead);
    }
    if (oldVersion < _bookShelvesVersion) {
      final batch = database.batch();
      for (final statement in _addBookShelvesStatements) {
        batch.execute(statement);
      }
      await batch.commit(noResult: true);
    }
    if (oldVersion < _streakMilestonesVersion) {
      await database.execute(_createStreakMilestonesTable);
    }
  }
}
