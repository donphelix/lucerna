import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/formats/exceptions/unsupported_format_exception.dart';
import 'package:lucerna/formats/format_registry.dart';

import '../support/fake_format_support.dart';
import '../support/fake_reader_adapter.dart';

void main() {
  final Uint8List anyFile = Uint8List.fromList([1, 2, 3]);
  final FakeReaderAdapter adapter = FakeReaderAdapter();

  test('gives a file to the first format that can open it', () {
    final FakeFormatSupport firstFormat = FakeFormatSupport(
      adapter,
      formatId: 'first',
      opensEveryFile: true,
    );
    final FormatRegistry registry = FormatRegistry([
      FakeFormatSupport(adapter, formatId: 'cannot-open'),
      firstFormat,
      FakeFormatSupport(adapter, formatId: 'second', opensEveryFile: true),
    ]);

    expect(registry.detect(anyFile), same(firstFormat));
  });

  test('refuses a file no format can open', () {
    final FormatRegistry registry = FormatRegistry([
      FakeFormatSupport(adapter),
    ]);

    expect(
      () => registry.detect(anyFile),
      throwsA(isA<UnsupportedFormatException>()),
    );
  });

  test('finds a format by its id and lists every file extension', () {
    final FakeFormatSupport wordFormat = FakeFormatSupport(
      adapter,
      formatId: 'docx',
    );
    final FormatRegistry registry = FormatRegistry([
      FakeFormatSupport(adapter, formatId: 'epub'),
      wordFormat,
    ]);

    expect(registry.byFormatId('docx'), same(wordFormat));
    expect(registry.fileExtensions, ['epub', 'docx']);
  });
}
