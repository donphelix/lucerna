import 'dart:typed_data';

import 'book_parser.dart';

abstract interface class FormatSupport {
  String get formatId;

  List<String> get fileExtensions;

  bool canOpen(Uint8List fileBytes);

  BookParser createParser();
}
