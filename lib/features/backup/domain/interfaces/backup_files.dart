import 'dart:typed_data';

abstract interface class BackupFiles {
  Future<bool> save(String fileName, Uint8List backup);

  Future<Stream<List<int>>?> pick();
}
