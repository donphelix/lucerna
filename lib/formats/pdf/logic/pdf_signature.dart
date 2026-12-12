import 'dart:convert';
import 'dart:typed_data';

abstract final class PdfSignature {
  static const _signature = '%PDF-';
  static const _longestLeadingJunk = 1024;

  static bool isInFile(Uint8List fileBytes) {
    final int searchedLength =
        fileBytes.length < _longestLeadingJunk + _signature.length
        ? fileBytes.length
        : _longestLeadingJunk + _signature.length;
    final String fileStart = latin1.decode(
      Uint8List.sublistView(fileBytes, 0, searchedLength),
    );
    return fileStart.contains(_signature);
  }
}
