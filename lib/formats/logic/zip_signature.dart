import 'dart:typed_data';

abstract final class ZipSignature {
  static const _signature = [0x50, 0x4B, 0x03, 0x04];

  static bool startsFile(Uint8List fileBytes) {
    if (fileBytes.length < _signature.length) {
      return false;
    }
    for (int index = 0; index < _signature.length; index++) {
      if (fileBytes[index] != _signature[index]) {
        return false;
      }
    }
    return true;
  }
}
