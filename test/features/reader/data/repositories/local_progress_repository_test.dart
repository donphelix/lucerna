import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/features/reader/data/repositories/local_progress_repository.dart';
import 'package:lucerna/formats/models/locator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  final savedAt = DateTime(2026, 11, 29, 10);
  late Database database;
  late LocalProgressRepository repository;

  setUp(() async {
    database = await AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath);
    await database.insert('books', {
      'id': 'walden',
      'title': 'Walden',
      'author': 'Henry David Thoreau',
      'format': 'epub',
      'added_at': 0,
    });
    repository = LocalProgressRepository(database, clock: () => savedAt);
  });

  tearDown(() => database.close());

  test('remembers the latest position of a book', () async {
    await repository.save(
      const Locator(
        bookId: 'walden',
        chapterIndex: 1,
        chapterProgression: 0.2,
        bookProgression: 0.1,
      ),
    );
    await repository.save(
      const Locator(
        bookId: 'walden',
        chapterIndex: 3,
        chapterProgression: 0.5,
        bookProgression: 0.4,
      ),
    );

    final savedLocator = await repository.findByBookId('walden');

    expect(savedLocator?.chapterIndex, 3);
    expect(savedLocator?.chapterProgression, 0.5);
    expect(savedLocator?.bookProgression, 0.4);
    final rows = await database.query('locators');
    expect(rows.single['updated_at'], savedAt.millisecondsSinceEpoch);
  });

  test('has no position for a book that was never opened', () async {
    expect(await repository.findByBookId('walden'), isNull);
  });
}
