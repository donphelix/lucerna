import 'dart:typed_data';

abstract final class OldWordSignature {
  static const _compoundFileSignature = [
    0xD0,
    0xCF,
    0x11,
    0xE0,
    0xA1,
    0xB1,
    0x1A,
    0xE1,
  ];

  static bool startsFile(Uint8List fileBytes) {
    if (fileBytes.length < _compoundFileSignature.length) {
      return false;
    }
    for (int index = 0; index < _compoundFileSignature.length; index++) {
      if (fileBytes[index] != _compoundFileSignature[index]) {
        return false;
      }
    }
    return true;
  }
}
