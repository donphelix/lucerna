import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path/path.dart' as path;

import 'package:lucerna/formats/epub/parsing/epub_archive_extractor.dart';
import 'package:lucerna/formats/epub/parsing/epub_content.dart';
import 'package:lucerna/formats/epub/parsing/epub_manifest.dart';
import 'package:lucerna/formats/epub/parsing/epub_package_document.dart';
import 'package:lucerna/formats/epub/parsing/epub_svg_cover.dart';
import 'package:lucerna/formats/epub/parsing/epub_table_of_contents_reader.dart';
import 'package:lucerna/formats/interfaces/book_parser.dart';
import 'package:lucerna/formats/models/book_metadata.dart';

class EpubParser implements BookParser {
  const EpubParser();

  static const _smallestCountedChapterSize = 1;

  @override
  Future<BookMetadata> parse(
    Uint8List fileBytes,
    Directory bookDirectory,
  ) async {
    final content = EpubContent(
      Directory(path.join(bookDirectory.path, EpubManifest.contentFolderName)),
    );
    await EpubArchiveExtractor.extract(fileBytes, content.directory);

    final package = await EpubPackageDocument.read(content);
    final chapterPaths = package.chapterPaths;
    if (chapterPaths.isEmpty) {
      throw const FormatException('This EPUB has no readable chapters.');
    }

    await EpubManifest(
      chapterPaths: chapterPaths,
      chapterSizes: [
        for (final chapterPath in chapterPaths)
          await _sizeForProgress(content, chapterPath),
      ],
      tableOfContents: await EpubTableOfContentsReader(content)
          .readOrEmptyWhenBroken(package, chapterPaths),
    ).save(bookDirectory);

    return BookMetadata(
      title: package.title,
      author: package.author,
      coverPath: await _coverPath(
        content,
        package.coverImagePath,
        bookDirectory,
      ),
    );
  }

  static Future<int> _sizeForProgress(
    EpubContent content,
    String chapterPath,
  ) async {
    final chapterFile = content.fileAt(chapterPath);
    if (!await chapterFile.exists()) {
      return _smallestCountedChapterSize;
    }
    return max(_smallestCountedChapterSize, await chapterFile.length());
  }

  static Future<String?> _coverPath(
    EpubContent content,
    String? coverImagePath,
    Directory bookDirectory,
  ) async {
    if (coverImagePath == null) {
      return null;
    }
    final coverFile = content.fileAt(coverImagePath);
    if (!await coverFile.exists()) {
      return null;
    }
    if (EpubSvgCover.isSvg(coverImagePath)) {
      return EpubSvgCover(content)
          .rasterCoverPath(coverImagePath, bookDirectory);
    }
    return coverFile.path;
  }
}
