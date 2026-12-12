import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/library/domain/interfaces/book_repository.dart';
import 'package:lucerna/features/library/domain/models/book_reading_history.dart';

class InMemoryBookRepository implements BookRepository {
  InMemoryBookRepository([List<Book> initialBooks = const []])
    : _booksById = {for (final book in initialBooks) book.id: book};

  final Map<String, Book> _booksById;
  int addCount = 0;
  final readingHistories = <String, BookReadingHistory>{};

  @override
  Future<void> add(Book book) async {
    addCount++;
    _booksById[book.id] = book;
  }

  @override
  Future<void> delete(String bookId) async => _booksById.remove(bookId);

  @override
  Future<Book?> findById(String bookId) async => _booksById[bookId];

  @override
  Future<Book?> findByTitleAndAuthor(String title, String author) async =>
      _booksById.values
          .where(
            (book) =>
                _comparable(book.title) == _comparable(title) &&
                _comparable(book.author) == _comparable(author),
          )
          .firstOrNull;

  static String _comparable(String text) => text.trim().toLowerCase();

  @override
  Future<List<Book>> getAll() async => _booksById.values.toList();

  @override
  Future<void> setFavourite(String bookId, {required bool isFavourite}) async =>
      _change(bookId, (book) => book.copyWith(isFavourite: isFavourite));

  @override
  Future<void> markFinished(String bookId, DateTime finishedAt) async =>
      _change(
        bookId,
        (book) => book.copyWith(finishedAt: finishedAt, clearSetAside: true),
      );

  @override
  Future<void> markUnfinished(String bookId) async =>
      _change(bookId, (book) => book.copyWith(clearFinished: true));

  @override
  Future<void> setAside(String bookId, DateTime setAsideAt) async =>
      _change(bookId, (book) => book.copyWith(setAsideAt: setAsideAt));

  @override
  Future<void> takeUpAgain(String bookId) async =>
      _change(bookId, (book) => book.copyWith(clearSetAside: true));

  void _change(String bookId, Book Function(Book book) change) {
    final book = _booksById[bookId];
    if (book != null) {
      _booksById[bookId] = change(book);
    }
  }

  @override
  Future<BookReadingHistory> readingHistoryOf(String bookId) async =>
      readingHistories[bookId] ?? BookReadingHistory.none;
}
