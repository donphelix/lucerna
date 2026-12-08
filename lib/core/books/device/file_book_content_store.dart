import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as path;

import 'package:lucerna/core/books/interfaces/book_content_store.dart';

class FileBookContentStore implements BookContentStore {
  const FileBookContentStore(this._booksDirectory);

  static const folderName = 'books';

  final Directory _booksDirectory;

  @override
  Future<void> write(String bookId, String filePath, Uint8List bytes) async {
    final File? file = _fileInsideBook(bookId, filePath);
    if (file == null) {
      throw FileSystemException('This path is outside the book', filePath);
    }
    await file.create(recursive: true);
    await file.writeAsBytes(bytes);
  }

  @override
  Future<Uint8List?> read(String bookId, String filePath) async {
    final File? file = _fileInsideBook(bookId, filePath);
    if (file == null || !await file.exists()) {
      return null;
    }
    return file.readAsBytes();
  }

  @override
  Future<void> deleteBook(String bookId) async {
    final Directory? bookDirectory = _bookDirectory(bookId);
    if (bookDirectory != null && await bookDirectory.exists()) {
      await bookDirectory.delete(recursive: true);
    }
  }

  Directory? _bookDirectory(String bookId) {
    final String bookDirectoryPath = path.normalize(
      path.join(_booksDirectory.path, bookId),
    );
    final bool isInsideBooks = path.isWithin(
      _booksDirectory.path,
      bookDirectoryPath,
    );
    return isInsideBooks ? Directory(bookDirectoryPath) : null;
  }

  File? _fileInsideBook(String bookId, String filePath) {
    final Directory? bookDirectory = _bookDirectory(bookId);
    if (bookDirectory == null) {
      return null;
    }
    final String fullPath = path.normalize(
      path.join(bookDirectory.path, filePath),
    );
    return path.isWithin(bookDirectory.path, fullPath) ? File(fullPath) : null;
  }
}
