import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/formats/docx/docx_format.dart';
import 'package:lucerna/formats/epub/epub_format.dart';
import 'package:lucerna/formats/format_registry.dart';
import 'package:lucerna/formats/pdf/device/pdfrx_document_reader.dart';
import 'package:lucerna/formats/pdf/device/pdfrx_page_viewer.dart';
import 'package:lucerna/formats/pdf/pdf_format.dart';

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
    PdfFormat(
      ref.watch(bookContentStoreProvider),
      const PdfrxDocumentReader(),
      PdfrxPageViewer.new,
    ),
  ]),
);
