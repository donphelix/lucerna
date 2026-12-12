import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/formats/docx/docx_format.dart';
import 'package:lucerna/formats/epub/epub_format.dart';
import 'package:lucerna/formats/format_registry.dart';

import '../../support/docx_builder.dart';
import '../../support/epub_builder.dart';
import '../../support/fake_book_content_server.dart';
import '../../support/in_memory_book_content_store.dart';

void main() {
  final DocxFormat docxFormat = DocxFormat(
    InMemoryBookContentStore(),
    FakeBookContentServer(),
  );
  final Uint8List wordDocument = DocxBuilder(
    body: [DocxBuilder.paragraph('Text.')],
  ).build();

  test('recognises a Word document', () {
    expect(docxFormat.canOpen(wordDocument), isTrue);
  });

  test('never takes an EPUB for a Word document', () {
    final Archive epubWithWordParts =
        ZipDecoder().decodeBytes(const EpubBuilder().build())
          ..addFile(ArchiveFile.string('word/document.xml', '<w:document/>'))
          ..addFile(ArchiveFile.string('[Content_Types].xml', '<Types/>'));

    expect(docxFormat.canOpen(const EpubBuilder().build()), isFalse);
    expect(
      docxFormat.canOpen(ZipEncoder().encodeBytes(epubWithWordParts)),
      isFalse,
    );
  });

  test('rejects other zips and files that are not zips', () {
    final Archive notes = Archive()
      ..addFile(ArchiveFile.string('notes.txt', 'hi'));

    expect(docxFormat.canOpen(ZipEncoder().encodeBytes(notes)), isFalse);
    expect(
      docxFormat.canOpen(Uint8List.fromList(utf8.encode('%PDF-1.7'))),
      isFalse,
    );
  });

  test('offers the docx extension', () {
    expect(docxFormat.fileExtensions, ['docx']);
  });

  test('a registry with EPUB first gives each file to its own format', () {
    final EpubFormat epubFormat = EpubFormat(
      InMemoryBookContentStore(),
      FakeBookContentServer(),
    );
    final FormatRegistry registry = FormatRegistry([epubFormat, docxFormat]);

    expect(registry.detect(const EpubBuilder().build()), same(epubFormat));
    expect(registry.detect(wordDocument), same(docxFormat));
  });
}
