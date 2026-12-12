import 'package:flutter/foundation.dart';

import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/formats/interfaces/book_parser.dart';
import 'package:lucerna/formats/models/book_metadata.dart';
import 'package:lucerna/formats/pdf/interfaces/pdf_document_reader.dart';
import 'package:lucerna/formats/pdf/models/pdf_document_content.dart';
import 'package:lucerna/formats/pdf/parsing/pdf_book_index.dart';
import 'package:lucerna/formats/pdf/parsing/pdf_info_reader.dart';

class PdfParser implements BookParser {
  const PdfParser(this._documentReader);

  static const documentPath = 'book.pdf';
  static const coverPath = 'cover.png';

  final PdfDocumentReader _documentReader;

  @override
  Future<BookMetadata> parse(Uint8List fileBytes, BookFiles bookFiles) async {
    final PdfDocumentContent content = await _documentReader.read(
      fileBytes,
      documentName: bookFiles.bookId,
    );
    if (content.pageCount == 0) {
      throw const FormatException('This PDF has no pages.');
    }
    await bookFiles.write(documentPath, fileBytes);
    await PdfBookIndex(
      wordsPerPage: content.wordsPerPage,
      tableOfContents: content.tableOfContents,
    ).save(bookFiles);
    final Uint8List? coverImage = content.coverImage;
    if (coverImage != null) {
      await bookFiles.write(coverPath, coverImage);
    }
    final BookMetadata info = await compute(PdfInfoReader.read, fileBytes);
    return BookMetadata(
      title: info.title,
      author: info.author,
      coverPath: coverImage == null ? null : coverPath,
    );
  }
}
