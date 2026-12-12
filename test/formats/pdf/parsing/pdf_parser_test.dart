import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/formats/models/book_metadata.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';
import 'package:lucerna/formats/pdf/models/pdf_document_content.dart';
import 'package:lucerna/formats/pdf/parsing/pdf_book_index.dart';
import 'package:lucerna/formats/pdf/parsing/pdf_parser.dart';

import '../../../support/fake_pdf_document_reader.dart';
import '../../../support/in_memory_book_content_store.dart';

void main() {
  final Uint8List documentBytes = Uint8List.fromList(
    latin1.encode(
      '%PDF-1.4\n9 0 obj\n<< /Title (Walden) /Author (Thoreau) >>\nendobj\n'
      'trailer\n<< /Info 9 0 R >>\n',
    ),
  );
  final Uint8List coverImage = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]);
  late InMemoryBookContentStore store;
  late BookFiles bookFiles;

  setUp(() {
    store = InMemoryBookContentStore();
    bookFiles = BookFiles(store, 'walden');
  });

  test('keeps the PDF as it is, with its index and cover', () async {
    final FakePdfDocumentReader documentReader = FakePdfDocumentReader(
      PdfDocumentContent(
        wordsPerPage: const [120, 0, 340],
        tableOfContents: const [
          TableOfContentsEntry(title: 'Economy', chapterIndex: 0),
          TableOfContentsEntry(title: 'Solitude', chapterIndex: 2),
        ],
        coverImage: coverImage,
      ),
    );

    final BookMetadata metadata = await PdfParser(documentReader)
        .parse(documentBytes, bookFiles);

    expect(documentReader.lastDocumentName, 'walden');
    expect(await bookFiles.read(PdfParser.documentPath), documentBytes);
    expect(await bookFiles.read(PdfParser.coverPath), coverImage);
    final PdfBookIndex index = await PdfBookIndex.load(bookFiles);
    expect(index.wordsPerPage, [120, 0, 340]);
    expect(
      index.tableOfContents.map((entry) => (entry.title, entry.chapterIndex)),
      [('Economy', 0), ('Solitude', 2)],
    );
    expect(metadata.title, 'Walden');
    expect(metadata.author, 'Thoreau');
    expect(metadata.coverPath, PdfParser.coverPath);
  });

  test('has no cover when the first page could not be drawn', () async {
    final BookMetadata metadata = await PdfParser(
      FakePdfDocumentReader(const PdfDocumentContent(wordsPerPage: [10])),
    ).parse(documentBytes, bookFiles);

    expect(metadata.coverPath, isNull);
    expect(await bookFiles.read(PdfParser.coverPath), isNull);
  });

  test('rejects a PDF without pages', () async {
    await expectLater(
      PdfParser(
        FakePdfDocumentReader(const PdfDocumentContent(wordsPerPage: [])),
      ).parse(documentBytes, bookFiles),
      throwsFormatException,
    );
    expect(store.filesOf('walden'), isEmpty);
  });
}
