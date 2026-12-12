import 'dart:typed_data';

import 'package:lucerna/formats/pdf/interfaces/pdf_document_reader.dart';
import 'package:lucerna/formats/pdf/models/pdf_document_content.dart';

class FakePdfDocumentReader implements PdfDocumentReader {
  FakePdfDocumentReader(this.content);

  final PdfDocumentContent content;
  String? lastDocumentName;

  @override
  Future<PdfDocumentContent> read(
    Uint8List documentBytes, {
    required String documentName,
  }) async {
    lastDocumentName = documentName;
    return content;
  }
}
