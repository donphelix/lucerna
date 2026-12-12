import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'package:lucerna/core/book_server/book_content_server.dart';
import 'package:lucerna/core/books/interfaces/book_content_store.dart';
import 'package:lucerna/formats/docx/parsing/docx_package.dart';
import 'package:lucerna/formats/docx/parsing/docx_parser.dart';
import 'package:lucerna/formats/epub/display/epub_adapter.dart';
import 'package:lucerna/formats/interfaces/book_parser.dart';
import 'package:lucerna/formats/interfaces/format_support.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';
import 'package:lucerna/formats/logic/zip_signature.dart';

class DocxFormat implements FormatSupport {
  const DocxFormat(this._store, this._contentServer);

  static const id = 'docx';

  static const _epubMimeTypeEntryName = 'mimetype';

  final BookContentStore _store;
  final BookContentServer _contentServer;

  @override
  String get formatId => id;

  @override
  List<String> get fileExtensions => const [id];

  @override
  bool canOpen(Uint8List fileBytes) {
    if (!ZipSignature.startsFile(fileBytes)) {
      return false;
    }
    try {
      final Archive archive = ZipDecoder().decodeBytes(fileBytes);
      return archive.findFile(DocxPackage.documentPath) != null &&
          archive.findFile(DocxPackage.contentTypesPath) != null &&
          archive.findFile(_epubMimeTypeEntryName) == null;
    } on Object {
      return false;
    }
  }

  @override
  BookParser createParser() => const DocxParser();

  @override
  ReaderAdapter createAdapter() => EpubAdapter(_store, _contentServer);
}
