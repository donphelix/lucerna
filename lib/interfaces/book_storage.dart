import 'dart:io';

abstract interface class BookStorage {
  Directory bookDirectory(String bookId);

  Future<Directory> createBookDirectory(String bookId);

  Future<void> deleteBookDirectory(String bookId);
}
