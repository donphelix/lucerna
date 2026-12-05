import 'dart:typed_data';

import 'package:lucerna/formats/interfaces/book_parser.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';

abstract interface class FormatSupport {
  String get formatId;

  List<String> get fileExtensions;

  bool canOpen(Uint8List fileBytes);

  BookParser createParser();

  ReaderAdapter createAdapter();
}
