import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/books/storage/file_book_storage.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/features/library/data/repositories/local_book_repository.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  final booksDirectory = Directory('/library/books');
  late Database database;
  late LocalBookRepository repository;

  Book bookNamed(
    String bookId, {
    required int addedAtMinute,
    String? coverPath,
  }) => Book(
    id: bookId,
    title: 'Title of $bookId',
    author: 'Author of $bookId',
    formatId: 'epub',
    addedAt: DateTime.fromMillisecondsSinceEpoch(
      addedAtMinute * Duration.millisecondsPerMinute,
    ),
    coverPath: coverPath,
  );

  setUp(() async {
    database = await AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath);
    repository = LocalBookRepository(database, FileBookStorage(booksDirectory));
  });

  tearDown(() => database.close());

  test('sums the timed reading of a book and when it began', () async {
    await repository.add(bookNamed('walden', addedAtMinute: 1));
    Future<void> addSession(String bookId, int startedAt, int endedAt) =>
        database.insert('sessions', {
          'book_id': bookId,
          'started_at': startedAt,
          'ended_at': endedAt,
          'start_progress': 0.0,
          'end_progress': 0.1,
        });
    await addSession('walden', 0, 0);
    await addSession('walden', 600000, 1800000);
    await addSession('walden', 7200000, 7500000);
    await addSession('emma', 100000, 900000);

    final history = await repository.readingHistoryOf('walden');

    expect(history.readingTime, const Duration(minutes: 25));
    expect(history.firstReadAt, DateTime.fromMillisecondsSinceEpoch(600000));
    expect(
      (await repository.readingHistoryOf('dracula')).readingTime,
      Duration.zero,
    );
  });

  test('stores a book and finds it again', () async {
    final coverPath = path.join(
      booksDirectory.path,
      'walden',
      'content',
      'cover.png',
    );
    await repository.add(
      bookNamed('walden', addedAtMinute: 1, coverPath: coverPath),
    );

    final storedBook = await repository.findById('walden');

    expect(storedBook?.title, 'Title of walden');
    expect(storedBook?.author, 'Author of walden');
    expect(storedBook?.formatId, 'epub');
    expect(
      storedBook?.addedAt,
      DateTime.fromMillisecondsSinceEpoch(Duration.millisecondsPerMinute),
    );
    expect(storedBook?.coverPath, coverPath);
    expect(storedBook?.readingProgress, 0);
  });

  test('stores the cover path relative to the book folder', () async {
    await repository.add(
      bookNamed(
        'walden',
        addedAtMinute: 1,
        coverPath: path.join(booksDirectory.path, 'walden', 'cover.png'),
      ),
    );

    final rows = await database.query('books', columns: ['cover']);

    expect(rows.single['cover'], 'cover.png');
  });

  test('finds a book by title and author ignoring case and spaces', () async {
    await repository.add(bookNamed('walden', addedAtMinute: 1));

    final foundBook = await repository.findByTitleAndAuthor(
      '  title of WALDEN ',
      'author of walden',
    );

    expect(foundBook?.id, 'walden');
    expect(
      await repository.findByTitleAndAuthor('Title of walden', 'Someone else'),
      isNull,
    );
  });

  test('returns nothing for an unknown book', () async {
    expect(await repository.findById('missing'), isNull);
  });

  test(
    'lists the most recently read or added books first, with their progress',
    () async {
      await repository.add(bookNamed('older', addedAtMinute: 1));
      await repository.add(bookNamed('newer', addedAtMinute: 2));
      await repository.add(bookNamed('read', addedAtMinute: 0));
      await database.insert('locators', {
        'book_id': 'read',
        'chapter': 2,
        'progression': 0.5,
        'total': 0.4,
        'updated_at': 3 * Duration.millisecondsPerMinute,
      });

      final books = await repository.getAll();

      expect(books.map((book) => book.id), ['read', 'newer', 'older']);
      expect(books.first.readingProgress, 0.4);
      expect(
        books.first.lastReadAt,
        DateTime.fromMillisecondsSinceEpoch(3 * Duration.millisecondsPerMinute),
      );
      expect(books.last.lastReadAt, isNull);
    },
  );

  test('deletes a book', () async {
    await repository.add(bookNamed('walden', addedAtMinute: 1));

    await repository.delete('walden');

    expect(await repository.getAll(), isEmpty);
  });

  test('works out how much of each book was read', () async {
    await repository.add(bookNamed('walden', addedAtMinute: 1));
    await repository.add(bookNamed('emma', addedAtMinute: 2));
    Future<void> addReadStretch(String bookId, double start, double end) =>
        database.insert('sessions', {
          'book_id': bookId,
          'started_at': 0,
          'ended_at': 60000,
          'start_progress': start,
          'end_progress': end,
        });
    await addReadStretch('walden', 0.0, 0.2);
    await addReadStretch('walden', 0.1, 0.3);
    await addReadStretch('walden', 0.6, 0.7);
    await database.insert('sessions', {
      'book_id': 'walden',
      'started_at': 0,
      'ended_at': 60000,
    });

    final readFractions = {
      for (final book in await repository.getAll()) book.id: book.readFraction,
    };

    expect(readFractions['walden'], closeTo(0.4, 1e-9));
    expect(readFractions['emma'], 0);
    expect(
      (await repository.findById('walden'))!.readFraction,
      closeTo(0.4, 1e-9),
    );
  });

  test('remembers favourites, finished and set-aside books', () async {
    await repository.add(bookNamed('walden', addedAtMinute: 1));
    final finishedAt = DateTime(2026, 12, 1, 21);
    final setAsideAt = DateTime(2026, 12, 1, 20);

    await repository.setFavourite('walden', isFavourite: true);
    await repository.setAside('walden', setAsideAt);
    final setAsideBook = (await repository.findById('walden'))!;
    await repository.markFinished('walden', finishedAt);
    final finishedBook = (await repository.findById('walden'))!;

    expect(setAsideBook.isFavourite, isTrue);
    expect(setAsideBook.setAsideAt, setAsideAt);
    expect(finishedBook.finishedAt, finishedAt);
    expect(finishedBook.isSetAside, isFalse);

    await repository.setAside('walden', setAsideAt);
    await repository.takeUpAgain('walden');
    await repository.setFavourite('walden', isFavourite: false);
    final takenUpBook = (await repository.findById('walden'))!;

    expect(takenUpBook.isSetAside, isFalse);
    expect(takenUpBook.isFavourite, isFalse);
  });
}
