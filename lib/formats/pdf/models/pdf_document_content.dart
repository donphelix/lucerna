import 'dart:typed_data';

import 'package:lucerna/formats/models/table_of_contents_entry.dart';

class PdfDocumentContent {
  const PdfDocumentContent({
    required this.wordsPerPage,
    this.tableOfContents = const [],
    this.coverImage,
  });

  final List<int> wordsPerPage;
  final List<TableOfContentsEntry> tableOfContents;
  final Uint8List? coverImage;

  int get pageCount => wordsPerPage.length;
}
