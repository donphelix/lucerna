import 'dart:io';
import 'dart:typed_data';

import 'package:lucerna/formats/models/book_metadata.dart';

abstract interface class BookParser {
  Future<BookMetadata> parse(Uint8List fileBytes, Directory bookDirectory);
}
