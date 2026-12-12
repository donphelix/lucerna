import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/formats/docx/docx_format.dart';
import 'package:lucerna/formats/epub/epub_format.dart';
import 'package:lucerna/formats/format_registry.dart';

final formatRegistryProvider = Provider<FormatRegistry>(
  (ref) => FormatRegistry([
    EpubFormat(
      ref.watch(bookContentStoreProvider),
      ref.watch(bookServerProvider),
    ),
    DocxFormat(
      ref.watch(bookContentStoreProvider),
      ref.watch(bookServerProvider),
    ),
  ]),
);
