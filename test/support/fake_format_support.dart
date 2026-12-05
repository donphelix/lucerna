import 'dart:typed_data';

import 'package:lucerna/formats/interfaces/book_parser.dart';
import 'package:lucerna/formats/interfaces/format_support.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';

class FakeFormatSupport implements FormatSupport {
  FakeFormatSupport(this.adapter);

  static const id = 'fake';

  final ReaderAdapter adapter;

  @override
  String get formatId => id;

  @override
  List<String> get fileExtensions => const [id];

  @override
  bool canOpen(Uint8List fileBytes) => false;

  @override
  BookParser createParser() =>
      throw StateError('The fake format only opens books.');

  @override
  ReaderAdapter createAdapter() => adapter;
}
