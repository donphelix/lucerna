import 'dart:typed_data';

abstract interface class BookContentStore {
  Future<void> write(String bookId, String filePath, Uint8List bytes);

  Future<Uint8List?> read(String bookId, String filePath);

  Future<void> deleteBook(String bookId);
}
