import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/library/domain/models/book_reading_history.dart';

abstract interface class BookRepository {
  Future<List<Book>> getAll();

  Future<Book?> findById(String bookId);

  Future<Book?> findByTitleAndAuthor(String title, String author);

  Future<void> add(Book book);

  Future<void> delete(String bookId);

  Future<void> setFavourite(String bookId, {required bool isFavourite});

  Future<void> markFinished(String bookId, DateTime finishedAt);

  Future<void> markUnfinished(String bookId);

  Future<void> setAside(String bookId, DateTime setAsideAt);

  Future<void> takeUpAgain(String bookId);

  Future<BookReadingHistory> readingHistoryOf(String bookId);
}
