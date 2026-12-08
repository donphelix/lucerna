import 'dart:typed_data';

abstract interface class LibraryBackups {
  Future<Uint8List> create();

  Future<void> prepareRestore(Stream<List<int>> backup);
}
