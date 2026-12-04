import 'dart:typed_data';

class PickedSong {
  const PickedSong({required this.fileName, required this.bytes});

  final String fileName;
  final Uint8List bytes;
}
