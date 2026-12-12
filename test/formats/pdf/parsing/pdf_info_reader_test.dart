import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/formats/models/book_metadata.dart';
import 'package:lucerna/formats/pdf/parsing/pdf_info_reader.dart';

void main() {
  BookMetadata infoOf(String fileText) =>
      PdfInfoReader.read(Uint8List.fromList(latin1.encode(fileText)));

  String pdfWithInfo(String infoObject, {String trailerExtras = ''}) =>
      '%PDF-1.4\n'
      '1 0 obj\n<< /Type /Catalog >>\nendobj\n'
      '$infoObject'
      'trailer\n<< /Root 1 0 R /Info 9 0 R $trailerExtras>>\n%%EOF\n';

  test('reads the title and author from the Info dictionary', () {
    final BookMetadata info = infoOf(
      pdfWithInfo(
        '9 0 obj\n<< /Title (Walden \\(1854\\)) /Author (Henry D. Thoreau) '
        '/Creator (Writer) >>\nendobj\n',
      ),
    );

    expect(info.title, 'Walden (1854)');
    expect(info.author, 'Henry D. Thoreau');
  });

  test('decodes UTF-16 hex strings and octal escapes', () {
    final BookMetadata info = infoOf(
      pdfWithInfo(
        '9 0 obj\n<< /Title <FEFF00C9007400E9> /Author (Caf\\351) >>\nendobj\n',
      ),
    );

    expect(info.title, 'Été');
    expect(info.author, 'Café');
  });

  test('follows a value stored in another object', () {
    final BookMetadata info = infoOf(
      pdfWithInfo(
        '9 0 obj\n<< /Title 12 0 R >>\nendobj\n'
        '12 0 obj\n(Leaves of Grass)\nendobj\n',
      ),
    );

    expect(info.title, 'Leaves of Grass');
    expect(info.author, isNull);
  });

  test('uses the last Info dictionary after an update', () {
    final BookMetadata info = infoOf(
      '${pdfWithInfo('9 0 obj\n<< /Title (Draft) >>\nendobj\n')}'
      '9 0 obj\n<< /Title (Final) >>\nendobj\n'
      'trailer\n<< /Info 9 0 R >>\n%%EOF\n',
    );

    expect(info.title, 'Final');
  });

  test('leaves out empty values and files without Info', () {
    expect(
      infoOf(pdfWithInfo('9 0 obj\n<< /Title ( ) >>\nendobj\n')).title,
      isNull,
    );
    expect(infoOf('%PDF-1.4\ntrailer\n<< /Root 1 0 R >>\n').title, isNull);
  });

  test('does not read the encrypted strings of a protected PDF', () {
    final BookMetadata info = infoOf(
      pdfWithInfo(
        '9 0 obj\n<< /Title (§¶æ) >>\nendobj\n',
        trailerExtras: '/Encrypt 20 0 R ',
      ),
    );

    expect(info.title, isNull);
  });
}
