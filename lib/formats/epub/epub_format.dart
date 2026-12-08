import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'package:lucerna/core/book_server/book_content_server.dart';
import 'package:lucerna/core/books/interfaces/book_content_store.dart';
import 'package:lucerna/formats/epub/display/epub_adapter.dart';
import 'package:lucerna/formats/epub/parsing/epub_parser.dart';
import 'package:lucerna/formats/interfaces/book_parser.dart';
import 'package:lucerna/formats/interfaces/format_support.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';

class EpubFormat implements FormatSupport {
  const EpubFormat(this._store, this._contentServer);

  static const id = 'epub';

  static const _zipSignature = [0x50, 0x4B, 0x03, 0x04];
  static const _localFileHeaderLength = 30;
  static const _fileNameLengthOffset = 26;
  static const _extraFieldLengthOffset = 28;
  static const _mimeTypeEntryName = 'mimetype';
  static const _epubMimeType = 'application/epub+zip';

  final BookContentStore _store;
  final BookContentServer _contentServer;

  @override
  String get formatId => id;

  @override
  List<String> get fileExtensions => const [id];

  @override
  bool canOpen(Uint8List fileBytes) =>
      _startsWithMimeTypeEntry(fileBytes) ||
      _containsMimeTypeEntryAnywhere(fileBytes);

  static bool _startsWithMimeTypeEntry(Uint8List fileBytes) {
    if (!_startsWithZipSignature(fileBytes)) {
      return false;
    }
    final fileNameLength = _readUint16(fileBytes, _fileNameLengthOffset);
    final extraFieldLength = _readUint16(fileBytes, _extraFieldLengthOffset);
    final entryDataOffset =
        _localFileHeaderLength + fileNameLength + extraFieldLength;
    return fileNameLength == _mimeTypeEntryName.length &&
        _asciiAt(fileBytes, _localFileHeaderLength, fileNameLength) ==
            _mimeTypeEntryName &&
        _asciiAt(fileBytes, entryDataOffset, _epubMimeType.length) ==
            _epubMimeType;
  }

  static bool _containsMimeTypeEntryAnywhere(Uint8List fileBytes) {
    if (!_startsWithZipSignature(fileBytes)) {
      return false;
    }
    try {
      final mimeTypeEntry = ZipDecoder()
          .decodeBytes(fileBytes)
          .findFile(_mimeTypeEntryName);
      if (mimeTypeEntry == null) {
        return false;
      }
      return ascii.decode(mimeTypeEntry.content, allowInvalid: true).trim() ==
          _epubMimeType;
    } on Object {
      return false;
    }
  }

  @override
  BookParser createParser() => const EpubParser();

  @override
  ReaderAdapter createAdapter() => EpubAdapter(_store, _contentServer);

  static bool _startsWithZipSignature(Uint8List fileBytes) {
    if (fileBytes.length < _localFileHeaderLength) {
      return false;
    }
    for (int index = 0; index < _zipSignature.length; index++) {
      if (fileBytes[index] != _zipSignature[index]) {
        return false;
      }
    }
    return true;
  }

  static int _readUint16(Uint8List fileBytes, int offset) =>
      ByteData.sublistView(fileBytes).getUint16(offset, Endian.little);

  static String? _asciiAt(Uint8List fileBytes, int offset, int length) {
    if (fileBytes.length < offset + length) {
      return null;
    }
    return ascii.decode(
      fileBytes.sublist(offset, offset + length),
      allowInvalid: true,
    );
  }
}
