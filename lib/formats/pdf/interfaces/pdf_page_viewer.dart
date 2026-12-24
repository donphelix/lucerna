import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/formats/models/wheel_scroll.dart';
import 'package:lucerna/formats/pdf/models/pdf_view_position.dart';

abstract interface class PdfPageViewer {
  Stream<PdfViewPosition> get positionChanges;

  Stream<WheelScroll> get wheelScrolls;

  void show(
    Uint8List documentBytes, {
    required String documentName,
    required PdfViewPosition startAt,
  });

  Future<void> goToPage(int pageIndex);

  void applyTheme(ReaderTheme theme);

  void applyLayout(ReaderLayout layout);

  Future<void> zoomTo(double zoom);

  Widget buildView();

  Future<void> close();
}
