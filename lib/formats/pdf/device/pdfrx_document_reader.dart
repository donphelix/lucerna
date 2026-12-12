import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';

import 'package:lucerna/formats/logic/word_count.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';
import 'package:lucerna/formats/pdf/interfaces/pdf_document_reader.dart';
import 'package:lucerna/formats/pdf/models/pdf_document_content.dart';

class PdfrxDocumentReader implements PdfDocumentReader {
  const PdfrxDocumentReader();

  static const coverHeight = 600.0;
  static const _whitePage = 0xFFFFFFFF;
  static const _firstPageNumber = 1;

  @override
  Future<PdfDocumentContent> read(
    Uint8List documentBytes, {
    required String documentName,
  }) async {
    await pdfrxFlutterInitialize();
    final PdfDocument document = await PdfDocument.openData(
      documentBytes,
      sourceName: documentName,
    );
    try {
      return PdfDocumentContent(
        wordsPerPage: await _wordsPerPage(document),
        tableOfContents: _tableOfContentsOf(
          await document.loadOutline(),
          document.pages.length,
        ),
        coverImage: await _coverOf(document),
      );
    } finally {
      await document.dispose();
    }
  }

  static Future<List<int>> _wordsPerPage(PdfDocument document) async => [
    for (final PdfPage page in document.pages)
      WordCount.of((await page.loadText())?.fullText ?? ''),
  ];

  static List<TableOfContentsEntry> _tableOfContentsOf(
    List<PdfOutlineNode> outline,
    int pageCount,
  ) => [
    for (final PdfOutlineNode node in outline) ...[
      if (node.dest case final PdfDest destination
          when node.title.trim().isNotEmpty &&
              destination.pageNumber >= _firstPageNumber &&
              destination.pageNumber <= pageCount)
        TableOfContentsEntry(
          title: node.title.trim(),
          chapterIndex: destination.pageNumber - _firstPageNumber,
        ),
      ..._tableOfContentsOf(node.children, pageCount),
    ],
  ];

  static Future<Uint8List?> _coverOf(PdfDocument document) async {
    if (document.pages.isEmpty) {
      return null;
    }
    final PdfPage firstPage = document.pages.first;
    final double coverWidth = coverHeight * firstPage.width / firstPage.height;
    final ui.Image? coverImage = await firstPage.renderForDisplay(
      width: coverWidth.round(),
      height: coverHeight.round(),
      fullWidth: coverWidth,
      fullHeight: coverHeight,
      backgroundColor: _whitePage,
    );
    if (coverImage == null) {
      return null;
    }
    try {
      final ByteData? pngBytes = await coverImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      return pngBytes?.buffer.asUint8List();
    } finally {
      coverImage.dispose();
    }
  }
}
