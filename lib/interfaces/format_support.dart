import 'dart:typed_data';

import 'book_parser.dart';
import 'reader_adapter.dart';

abstract interface class FormatSupport {
  String get formatId;

  List<String> get fileExtensions;

  bool canOpen(Uint8List fileBytes);

  BookParser createParser();

  ReaderAdapter createAdapter();
}
