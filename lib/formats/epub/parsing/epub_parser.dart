import 'dart:math';
import 'dart:typed_data';

import 'package:lucerna/core/books/models/book_files.dart';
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
  Future<BookMetadata> parse(Uint8List fileBytes, BookFiles bookFiles) async {
    await EpubArchiveExtractor.extract(fileBytes, bookFiles);
    final EpubContent content = EpubContent(bookFiles);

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
    ).save(bookFiles);

    return BookMetadata(
      title: package.title,
      author: package.author,
      coverPath: await _coverPath(content, package.coverImagePath, bookFiles),
    );
  }

  static Future<int> _sizeForProgress(
    EpubContent content,
    String chapterPath,
  ) async {
    final Uint8List? chapterBytes = await content.read(chapterPath);
    if (chapterBytes == null) {
      return _smallestCountedChapterSize;
    }
    return max(_smallestCountedChapterSize, chapterBytes.length);
  }

  static Future<String?> _coverPath(
    EpubContent content,
    String? coverImagePath,
    BookFiles bookFiles,
  ) async {
    if (coverImagePath == null || !await content.contains(coverImagePath)) {
      return null;
    }
    if (EpubSvgCover.isSvg(coverImagePath)) {
      return EpubSvgCover(content).rasterCoverPath(coverImagePath, bookFiles);
    }
    return EpubContent.bookPathOfLink(coverImagePath);
  }
}
