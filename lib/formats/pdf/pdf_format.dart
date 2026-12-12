import 'dart:typed_data';

import 'package:lucerna/core/books/interfaces/book_content_store.dart';
import 'package:lucerna/formats/interfaces/book_parser.dart';
import 'package:lucerna/formats/interfaces/format_support.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';
import 'package:lucerna/formats/pdf/display/pdf_adapter.dart';
import 'package:lucerna/formats/pdf/interfaces/pdf_document_reader.dart';
import 'package:lucerna/formats/pdf/interfaces/pdf_page_viewer.dart';
import 'package:lucerna/formats/pdf/logic/pdf_signature.dart';
import 'package:lucerna/formats/pdf/parsing/pdf_parser.dart';

class PdfFormat implements FormatSupport {
  const PdfFormat(this._store, this._documentReader, this._createViewer);

  static const id = 'pdf';

  final BookContentStore _store;
  final PdfDocumentReader _documentReader;
  final PdfPageViewer Function() _createViewer;

  @override
  String get formatId => id;

  @override
  List<String> get fileExtensions => const [id];

  @override
  bool canOpen(Uint8List fileBytes) => PdfSignature.isInFile(fileBytes);

  @override
  BookParser createParser() => PdfParser(_documentReader);

  @override
  ReaderAdapter createAdapter() => PdfAdapter(_store, _createViewer());
}
