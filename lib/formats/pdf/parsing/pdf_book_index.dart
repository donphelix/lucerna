import 'dart:convert';
import 'dart:typed_data';

import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/formats/models/chapter_words.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';

class PdfBookIndex {
  const PdfBookIndex({
    required this.wordsPerPage,
    this.tableOfContents = const [],
  });

  static const fileName = 'pdf_index.json';

  static const _wordsPerPageKey = 'wordsPerPage';
  static const _tableOfContentsKey = 'tableOfContents';
  static const _titleKey = 'title';
  static const _pageIndexKey = 'pageIndex';

  final List<int> wordsPerPage;
  final List<TableOfContentsEntry> tableOfContents;

  int get pageCount => wordsPerPage.length;

  int get lastPageIndex => pageCount - 1;

  bool get hasText => wordsPerPage.any((pageWords) => pageWords > 0);

  ChapterWords? wordsAt(int pageIndex, double pageProgression) {
    if (!hasText) {
      return null;
    }
    final int pageWords = wordsPerPage[pageIndex];
    return ChapterWords(
      wordsBeforePosition: (pageWords * pageProgression).round(),
      wordCount: pageWords,
    );
  }

  static Future<PdfBookIndex> load(BookFiles bookFiles) async {
    final Uint8List? indexBytes = await bookFiles.read(fileName);
    if (indexBytes == null) {
      throw const FormatException('This PDF has no index.');
    }
    final json = jsonDecode(utf8.decode(indexBytes)) as Map<String, Object?>;
    final List<Map<String, Object?>> tableOfContentsJson =
        (json[_tableOfContentsKey] as List).cast<Map<String, Object?>>();
    return PdfBookIndex(
      wordsPerPage: (json[_wordsPerPageKey] as List).cast<int>(),
      tableOfContents: [
        for (final entryJson in tableOfContentsJson)
          TableOfContentsEntry(
            title: entryJson[_titleKey] as String,
            chapterIndex: entryJson[_pageIndexKey] as int,
          ),
      ],
    );
  }

  Future<void> save(BookFiles bookFiles) => bookFiles.write(
    fileName,
    utf8.encode(
      jsonEncode({
        _wordsPerPageKey: wordsPerPage,
        _tableOfContentsKey: [
          for (final entry in tableOfContents)
            {_titleKey: entry.title, _pageIndexKey: entry.chapterIndex},
        ],
      }),
    ),
  );
}
