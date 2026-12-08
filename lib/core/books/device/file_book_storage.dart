import 'dart:io';

import 'package:path/path.dart' as path;

import 'package:lucerna/core/books/interfaces/book_storage.dart';

class FileBookStorage implements BookStorage {
  const FileBookStorage(this._booksDirectory);

  static const folderName = 'books';

  final Directory _booksDirectory;

  @override
  Directory bookDirectory(String bookId) =>
      Directory(path.join(_booksDirectory.path, bookId));

  @override
  Future<Directory> createBookDirectory(String bookId) =>
      bookDirectory(bookId).create(recursive: true);

  @override
  Future<void> deleteBookDirectory(String bookId) async {
    final directory = bookDirectory(bookId);
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }
}
