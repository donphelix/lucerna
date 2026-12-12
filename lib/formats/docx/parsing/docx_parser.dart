import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/formats/docx/models/docx_chapter.dart';
import 'package:lucerna/formats/docx/models/docx_conversion.dart';
import 'package:lucerna/formats/docx/parsing/docx_converter.dart';
import 'package:lucerna/formats/epub/parsing/epub_content.dart';
import 'package:lucerna/formats/epub/parsing/epub_manifest.dart';
import 'package:lucerna/formats/interfaces/book_parser.dart';
import 'package:lucerna/formats/models/book_metadata.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';

class DocxParser implements BookParser {
  const DocxParser();

  static const _chapterFilePrefix = 'chapter-';
  static const _chapterFileExtension = '.xhtml';
  static const _chapterNumberDigits = 3;

  @override
  Future<BookMetadata> parse(Uint8List fileBytes, BookFiles bookFiles) async {
    final DocxConversion conversion = await compute(
      DocxConverter.convert,
      fileBytes,
    );
    for (final MapEntry(key: mediaPath, value: mediaBytes)
        in conversion.mediaFiles.entries) {
      await bookFiles.write(_inContent(mediaPath), mediaBytes);
    }
    final List<String> chapterPaths = [];
    final List<int> chapterSizes = [];
    for (final (int chapterIndex, DocxChapter chapter)
        in conversion.chapters.indexed) {
      final String chapterPath = _chapterFileName(chapterIndex);
      final Uint8List chapterBytes = utf8.encode(chapter.xhtml);
      await bookFiles.write(_inContent(chapterPath), chapterBytes);
      chapterPaths.add(chapterPath);
      chapterSizes.add(chapterBytes.length);
    }
    await EpubManifest(
      chapterPaths: chapterPaths,
      chapterSizes: chapterSizes,
      tableOfContents: [
        for (final (int chapterIndex, DocxChapter chapter)
            in conversion.chapters.indexed)
          if (chapter.title case final String title)
            TableOfContentsEntry(title: title, chapterIndex: chapterIndex),
      ],
    ).save(bookFiles);
    final String? coverMediaPath = conversion.coverMediaPath;
    return BookMetadata(
      title: conversion.title,
      author: conversion.author,
      coverPath: coverMediaPath == null ? null : _inContent(coverMediaPath),
    );
  }

  static String _inContent(String contentPath) =>
      '${EpubContent.folderName}/$contentPath';

  static String _chapterFileName(int chapterIndex) =>
      '$_chapterFilePrefix'
      '${(chapterIndex + 1).toString().padLeft(_chapterNumberDigits, '0')}'
      '$_chapterFileExtension';
}
