import 'dart:typed_data';

import 'package:lucerna/core/books/interfaces/book_content_store.dart';

class BookFiles {
  const BookFiles(this._store, this.bookId);

  final BookContentStore _store;
  final String bookId;

  Future<Uint8List?> read(String filePath) => _store.read(bookId, filePath);

  Future<void> write(String filePath, Uint8List bytes) =>
      _store.write(bookId, filePath, bytes);
}
