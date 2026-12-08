import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'package:lucerna/core/books/interfaces/book_storage.dart';
import 'package:lucerna/core/books/logic/read_coverage.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/books/models/read_stretch.dart';
import 'package:lucerna/features/library/domain/interfaces/book_repository.dart';
import 'package:lucerna/features/library/domain/models/book_reading_history.dart';

class LocalBookRepository implements BookRepository {
  const LocalBookRepository(this._database, this._storage);

  static const _booksTable = 'books';
  static const _idColumn = 'id';
  static const _titleColumn = 'title';
  static const _authorColumn = 'author';
  static const _formatColumn = 'format';
  static const _coverColumn = 'cover';
  static const _addedAtColumn = 'added_at';
  static const _readingProgressColumn = 'reading_progress';
  static const _isFavouriteColumn = 'is_favourite';
  static const _finishedAtColumn = 'finished_at';
  static const _setAsideAtColumn = 'set_aside_at';
  static const _lastReadAtColumn = 'last_read_at';
  static const _unreadProgress = 0.0;
  static const _readStretchesOfBooks = '''
    SELECT book_id, start_progress, end_progress FROM sessions
    WHERE start_progress IS NOT NULL AND end_progress IS NOT NULL''';

  static const _readingHistoryOfBook = '''
    SELECT TOTAL(ended_at - started_at) AS reading_milliseconds,
      MIN(started_at) AS first_read_at
    FROM sessions WHERE book_id = ? AND ended_at > started_at''';

  static const _selectBooksWithProgress =
      '''
    SELECT books.*, locators.total AS $_readingProgressColumn,
      locators.updated_at AS $_lastReadAtColumn
    FROM books
    LEFT JOIN locators ON locators.book_id = books.id''';

  static const _mostRecentlyUsedFirst =
      'ORDER BY COALESCE(locators.updated_at, books.added_at) DESC';

  final Database _database;
  final BookStorage _storage;

  @override
  Future<List<Book>> getAll() async {
    final rows = await _database.rawQuery(
      '$_selectBooksWithProgress $_mostRecentlyUsedFirst',
    );
    final readFractions = await _readFractionsByBook();
    return [for (final row in rows) _bookFromRow(row, readFractions)];
  }

  @override
  Future<Book?> findById(String bookId) async {
    final rows = await _database.rawQuery(
      '$_selectBooksWithProgress WHERE books.id = ?',
      [bookId],
    );
    if (rows.isEmpty) {
      return null;
    }
    return _bookFromRow(rows.first, await _readFractionsByBook(bookId));
  }

  @override
  Future<Book?> findByTitleAndAuthor(String title, String author) async {
    final rows = await _database.rawQuery(
      '$_selectBooksWithProgress '
      'WHERE LOWER(TRIM(books.title)) = ? AND LOWER(TRIM(books.author)) = ?',
      [_comparable(title), _comparable(author)],
    );
    if (rows.isEmpty) {
      return null;
    }
    final bookId = rows.first[_idColumn]! as String;
    return _bookFromRow(rows.first, await _readFractionsByBook(bookId));
  }

  Future<Map<String, double>> _readFractionsByBook([String? onlyBookId]) async {
    final rows = await _database.rawQuery(
      onlyBookId == null
          ? _readStretchesOfBooks
          : '$_readStretchesOfBooks AND book_id = ?',
      [?onlyBookId],
    );
    final readStretchesByBook = <String, List<ReadStretch>>{};
    for (final row in rows) {
      (readStretchesByBook[row['book_id']! as String] ??= []).add(
        ReadStretch(
          start: (row['start_progress']! as num).toDouble(),
          end: (row['end_progress']! as num).toDouble(),
        ),
      );
    }
    return readStretchesByBook.map(
      (bookId, readStretches) =>
          MapEntry(bookId, ReadCoverage.fractionOf(readStretches)),
    );
  }

  static String _comparable(String text) => text.trim().toLowerCase();

  @override
  Future<BookReadingHistory> readingHistoryOf(String bookId) async {
    final row = (await _database.rawQuery(_readingHistoryOfBook, [
      bookId,
    ])).single;
    return BookReadingHistory(
      readingTime: Duration(
        milliseconds: (row['reading_milliseconds']! as num).round(),
      ),
      firstReadAt: _dateTimeOrNull(row['first_read_at']),
    );
  }

  @override
  Future<void> add(Book book) => _database.insert(_booksTable, {
    _idColumn: book.id,
    _titleColumn: book.title,
    _authorColumn: book.author,
    _formatColumn: book.formatId,
    _coverColumn: _relativeCoverPath(book),
    _addedAtColumn: book.addedAt.millisecondsSinceEpoch,
  });

  @override
  Future<void> delete(String bookId) => _database.delete(
    _booksTable,
    where: '$_idColumn = ?',
    whereArgs: [bookId],
  );

  @override
  Future<void> setFavourite(String bookId, {required bool isFavourite}) =>
      _updateBook(bookId, {_isFavouriteColumn: isFavourite ? 1 : 0});

  @override
  Future<void> markFinished(String bookId, DateTime finishedAt) =>
      _updateBook(bookId, {
        _finishedAtColumn: finishedAt.millisecondsSinceEpoch,
        _setAsideAtColumn: null,
      });

  @override
  Future<void> setAside(String bookId, DateTime setAsideAt) => _updateBook(
    bookId,
    {_setAsideAtColumn: setAsideAt.millisecondsSinceEpoch},
  );

  @override
  Future<void> takeUpAgain(String bookId) =>
      _updateBook(bookId, {_setAsideAtColumn: null});

  Future<void> _updateBook(String bookId, Map<String, Object?> changes) =>
      _database.update(
        _booksTable,
        changes,
        where: '$_idColumn = ?',
        whereArgs: [bookId],
      );

  static DateTime? _dateTimeOrNull(Object? millisecondsSinceEpoch) =>
      millisecondsSinceEpoch == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(millisecondsSinceEpoch as int);

  String? _relativeCoverPath(Book book) {
    final coverPath = book.coverPath;
    if (coverPath == null) {
      return null;
    }
    return path.relative(coverPath, from: _storage.bookDirectory(book.id).path);
  }

  Book _bookFromRow(
    Map<String, Object?> row,
    Map<String, double> readFractions,
  ) {
    final bookId = row[_idColumn] as String;
    final relativeCoverPath = row[_coverColumn] as String?;
    return Book(
      id: bookId,
      title: row[_titleColumn] as String,
      author: row[_authorColumn] as String,
      formatId: row[_formatColumn] as String,
      addedAt: DateTime.fromMillisecondsSinceEpoch(row[_addedAtColumn] as int),
      coverPath: relativeCoverPath == null
          ? null
          : path.join(_storage.bookDirectory(bookId).path, relativeCoverPath),
      readingProgress:
          (row[_readingProgressColumn] as num?)?.toDouble() ?? _unreadProgress,
      readFraction: readFractions[bookId] ?? _unreadProgress,
      isFavourite: row[_isFavouriteColumn] == 1,
      finishedAt: _dateTimeOrNull(row[_finishedAtColumn]),
      setAsideAt: _dateTimeOrNull(row[_setAsideAtColumn]),
      lastReadAt: _dateTimeOrNull(row[_lastReadAtColumn]),
    );
  }
}
