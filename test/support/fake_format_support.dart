import 'dart:typed_data';

import 'package:lucerna/formats/interfaces/book_parser.dart';
import 'package:lucerna/formats/interfaces/format_support.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';

class FakeFormatSupport implements FormatSupport {
  FakeFormatSupport(
    this.adapter, {
    this.formatId = id,
    this.opensEveryFile = false,
  });

  static const id = 'fake';

  final ReaderAdapter adapter;
  @override
  final String formatId;
  final bool opensEveryFile;

  @override
  List<String> get fileExtensions => [formatId];

  @override
  bool canOpen(Uint8List fileBytes) => opensEveryFile;

  @override
  BookParser createParser() =>
      throw StateError('The fake format only opens books.');

  @override
  ReaderAdapter createAdapter() => adapter;
}
