import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'package:lucerna/core/books/book.dart';
import 'package:lucerna/core/books/book_storage.dart';
import 'package:lucerna/features/library/domain/book_repository.dart';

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
  static const _unreadProgress = 0.0;

  static const _selectBooksWithProgress =
      '''
    SELECT books.*, locators.total AS $_readingProgressColumn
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
    return rows.map(_bookFromRow).toList();
  }

  @override
  Future<Book?> findById(String bookId) async {
    final rows = await _database.rawQuery(
      '$_selectBooksWithProgress WHERE books.id = ?',
      [bookId],
    );
    return rows.isEmpty ? null : _bookFromRow(rows.first);
  }

  @override
  Future<Book?> findByTitleAndAuthor(String title, String author) async {
    final rows = await _database.rawQuery(
      '$_selectBooksWithProgress '
      'WHERE LOWER(TRIM(books.title)) = ? AND LOWER(TRIM(books.author)) = ?',
      [_comparable(title), _comparable(author)],
    );
    return rows.isEmpty ? null : _bookFromRow(rows.first);
  }

  static String _comparable(String text) => text.trim().toLowerCase();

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

  String? _relativeCoverPath(Book book) {
    final coverPath = book.coverPath;
    if (coverPath == null) return null;
    return path.relative(coverPath, from: _storage.bookDirectory(book.id).path);
  }

  Book _bookFromRow(Map<String, Object?> row) {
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
    );
  }
}
