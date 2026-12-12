import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/formats/docx/docx_format.dart';
import 'package:lucerna/formats/epub/epub_format.dart';
import 'package:lucerna/formats/format_registry.dart';
import 'package:lucerna/formats/pdf/models/pdf_document_content.dart';
import 'package:lucerna/formats/pdf/pdf_format.dart';

import '../../support/docx_builder.dart';
import '../../support/epub_builder.dart';
import '../../support/fake_book_content_server.dart';
import '../../support/fake_pdf_document_reader.dart';
import '../../support/fake_pdf_page_viewer.dart';
import '../../support/in_memory_book_content_store.dart';

void main() {
  final PdfFormat pdfFormat = PdfFormat(
    InMemoryBookContentStore(),
    FakePdfDocumentReader(const PdfDocumentContent(wordsPerPage: [1])),
    FakePdfPageViewer.new,
  );

  Uint8List bytesOf(String text) => Uint8List.fromList(latin1.encode(text));

  test('recognises a PDF, even with a little junk before the header', () {
    expect(pdfFormat.canOpen(bytesOf('%PDF-1.7\n%âãÏÓ\n1 0 obj')), isTrue);
    expect(pdfFormat.canOpen(bytesOf('${'x' * 600}%PDF-1.4\n')), isTrue);
  });

  test('rejects files that are not PDFs', () {
    expect(pdfFormat.canOpen(bytesOf('${'x' * 2000}%PDF-1.4\n')), isFalse);
    expect(pdfFormat.canOpen(bytesOf('Plain text')), isFalse);
    expect(pdfFormat.canOpen(Uint8List(0)), isFalse);
    expect(pdfFormat.canOpen(const EpubBuilder().build()), isFalse);
  });

  test('offers the pdf extension', () {
    expect(pdfFormat.fileExtensions, ['pdf']);
  });

  test('a registry of EPUB, Word and PDF gives each file to its format', () {
    final EpubFormat epubFormat = EpubFormat(
      InMemoryBookContentStore(),
      FakeBookContentServer(),
    );
    final DocxFormat docxFormat = DocxFormat(
      InMemoryBookContentStore(),
      FakeBookContentServer(),
    );
    final FormatRegistry registry = FormatRegistry([
      epubFormat,
      docxFormat,
      pdfFormat,
    ]);

    expect(registry.detect(const EpubBuilder().build()), same(epubFormat));
    expect(
      registry.detect(
        DocxBuilder(body: [DocxBuilder.paragraph('Text.')]).build(),
      ),
      same(docxFormat),
    );
    expect(registry.detect(bytesOf('%PDF-1.7\n')), same(pdfFormat));
    expect(registry.fileExtensions, ['epub', 'docx', 'pdf']);
  });
}
