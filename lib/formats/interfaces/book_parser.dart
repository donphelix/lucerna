import 'dart:typed_data';

import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/formats/models/book_metadata.dart';

abstract interface class BookParser {
  Future<BookMetadata> parse(Uint8List fileBytes, BookFiles bookFiles);
}
