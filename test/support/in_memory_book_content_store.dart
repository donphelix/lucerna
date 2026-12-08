import 'dart:typed_data';

import 'package:lucerna/core/books/interfaces/book_content_store.dart';

class InMemoryBookContentStore implements BookContentStore {
  final Map<String, Map<String, Uint8List>> _filesByBook = {};
  final List<String> deletedBookIds = [];

  Map<String, Uint8List> filesOf(String bookId) => _filesByBook[bookId] ?? {};

  Iterable<String> get bookIds => _filesByBook.keys;

  @override
  Future<void> write(String bookId, String filePath, Uint8List bytes) async {
    _filesByBook.putIfAbsent(bookId, () => {})[filePath] = bytes;
  }

  @override
  Future<Uint8List?> read(String bookId, String filePath) async =>
      _filesByBook[bookId]?[filePath];

  @override
  Future<void> deleteBook(String bookId) async {
    deletedBookIds.add(bookId);
    _filesByBook.remove(bookId);
  }
}
