import 'package:lucerna/core/books/book.dart';
import 'package:lucerna/features/library/domain/book_repository.dart';

class InMemoryBookRepository implements BookRepository {
  InMemoryBookRepository([List<Book> initialBooks = const []])
    : _booksById = {for (final book in initialBooks) book.id: book};

  final Map<String, Book> _booksById;
  int addCount = 0;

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
  Future<List<Book>> getAll() async => _booksById.values.toList();
}
