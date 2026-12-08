import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';

import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/formats/epub/parsing/epub_content.dart';

abstract final class EpubArchiveExtractor {
  static Future<void> extract(Uint8List fileBytes, BookFiles bookFiles) async {
    final List<({String bookPath, Uint8List bytes})> entries = await compute(
      _decodeReportingCorruptionAsFormatException,
      fileBytes,
    );
    for (final entry in entries) {
      await bookFiles.write(entry.bookPath, entry.bytes);
    }
  }

  static List<({String bookPath, Uint8List bytes})>
  _decodeReportingCorruptionAsFormatException(Uint8List fileBytes) {
    try {
      return _decode(fileBytes);
    } on Object catch (decodingFailure) {
      throw FormatException('This is not a readable EPUB: $decodingFailure');
    }
  }

  static List<({String bookPath, Uint8List bytes})> _decode(
    Uint8List fileBytes,
  ) => [
    for (final ArchiveFile entry in ZipDecoder().decodeBytes(fileBytes).files)
      if (entry.isFile)
        if (EpubContent.bookPathOfEntry(entry.name) case final bookPath?)
          (bookPath: bookPath, bytes: entry.content),
  ];
}
