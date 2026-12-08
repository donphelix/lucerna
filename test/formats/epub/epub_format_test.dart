import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/formats/epub/epub_format.dart';

import '../../support/epub_builder.dart';
import '../../support/fake_book_content_server.dart';
import '../../support/in_memory_book_content_store.dart';

void main() {
  final epubFormat = EpubFormat(
    InMemoryBookContentStore(),
    FakeBookContentServer(),
  );

  Uint8List localHeaderWithExtraField() {
    final fileName = ascii.encode('mimetype');
    final extraField = [0xCA, 0xFE, 0x00, 0x00];
    final header = ByteData(30)
      ..setUint32(0, 0x04034B50, Endian.little)
      ..setUint16(26, fileName.length, Endian.little)
      ..setUint16(28, extraField.length, Endian.little);
    return Uint8List.fromList([
      ...header.buffer.asUint8List(),
      ...fileName,
      ...extraField,
      ...ascii.encode('application/epub+zip'),
    ]);
  }

  test('recognises an EPUB', () {
    expect(epubFormat.canOpen(const EpubBuilder().build()), isTrue);
  });

  test('recognises an EPUB whose mimetype entry has an extra field', () {
    expect(epubFormat.canOpen(localHeaderWithExtraField()), isTrue);
  });

  test('rejects a zip that is not an EPUB', () {
    final archive = Archive()..addFile(ArchiveFile.string('notes.txt', 'hi'));

    expect(epubFormat.canOpen(ZipEncoder().encodeBytes(archive)), isFalse);
  });

  test('rejects files that are not zips or are too short', () {
    expect(
      epubFormat.canOpen(Uint8List.fromList(utf8.encode('%PDF-1.7 ' * 8))),
      isFalse,
    );
    expect(epubFormat.canOpen(Uint8List.fromList([0x50, 0x4B])), isFalse);
  });

  test('offers the epub extension', () {
    expect(epubFormat.fileExtensions, ['epub']);
  });

  test(
    'accepts an EPUB whose mimetype entry is not the first or is compressed',
    () {
      final archive = Archive()
        ..addFile(ArchiveFile.string('META-INF/container.xml', '<container/>'))
        ..addFile(ArchiveFile.string('mimetype', 'application/epub+zip\n'));

      expect(epubFormat.canOpen(ZipEncoder().encodeBytes(archive)), isTrue);
    },
  );

  test('rejects a zip whose mimetype entry names another format', () {
    final archive = Archive()
      ..addFile(ArchiveFile.string('notes.txt', 'hi'))
      ..addFile(
        ArchiveFile.string(
          'mimetype',
          'application/vnd.oasis.opendocument.text',
        ),
      );

    expect(epubFormat.canOpen(ZipEncoder().encodeBytes(archive)), isFalse);
  });

  test('rejects a truncated zip', () {
    final archive = Archive()
      ..addFile(ArchiveFile.string('notes.txt', 'hi'))
      ..addFile(ArchiveFile.string('mimetype', 'application/epub+zip'));
    final zipBytes = ZipEncoder().encodeBytes(archive);

    expect(
      epubFormat.canOpen(
        Uint8List.sublistView(zipBytes, 0, zipBytes.length ~/ 2),
      ),
      isFalse,
    );
  });
}
