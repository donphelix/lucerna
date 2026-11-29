import 'package:lucerna/core/books/book.dart';

class BookImportResult {
  const BookImportResult({
    required this.book,
    required this.wasAlreadyInLibrary,
  });

  final Book book;
  final bool wasAlreadyInLibrary;
}
