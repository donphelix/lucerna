import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;

abstract final class EpubArchiveExtractor {
  static Future<void> extract(Uint8List fileBytes, Directory destination) =>
      compute(_extractReportingCorruptionAsFormatException, (
        fileBytes: fileBytes,
        destinationPath: destination.path,
      ));

  static void _extractReportingCorruptionAsFormatException(
    ({Uint8List fileBytes, String destinationPath}) job,
  ) {
    try {
      _extract(job.fileBytes, job.destinationPath);
    } on FileSystemException {
      rethrow;
    } on Object catch (decodingFailure) {
      throw FormatException('This is not a readable EPUB: $decodingFailure');
    }
  }

  static void _extract(Uint8List fileBytes, String destinationPath) {
    final archive = ZipDecoder().decodeBytes(fileBytes);
    for (final entry in archive.files.where((entry) => entry.isFile)) {
      final entryPath = path.normalize(path.join(destinationPath, entry.name));
      if (path.isWithin(destinationPath, entryPath)) {
        File(entryPath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(entry.content);
      }
    }
  }
}
