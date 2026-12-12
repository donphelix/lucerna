import 'dart:typed_data';

import 'package:lucerna/formats/pdf/models/pdf_document_content.dart';

abstract interface class PdfDocumentReader {
  Future<PdfDocumentContent> read(
    Uint8List documentBytes, {
    required String documentName,
  });
}
