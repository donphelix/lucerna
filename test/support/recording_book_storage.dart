import 'dart:io';

import 'package:lucerna/core/books/interfaces/book_storage.dart';

class RecordingBookStorage implements BookStorage {
  final deletedBookIds = <String>[];

  @override
  Directory bookDirectory(String bookId) => Directory('/books/$bookId');

  @override
  Future<Directory> createBookDirectory(String bookId) async =>
      bookDirectory(bookId);

  @override
  Future<void> deleteBookDirectory(String bookId) async =>
      deletedBookIds.add(bookId);
}
