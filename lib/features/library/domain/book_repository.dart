import 'package:lucerna/core/books/book.dart';

abstract interface class BookRepository {
  Future<List<Book>> getAll();

  Future<Book?> findById(String bookId);

  Future<void> add(Book book);

  Future<void> delete(String bookId);
}
