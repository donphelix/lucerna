import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/formats/models/wheel_scroll.dart';
import 'package:lucerna/formats/pdf/interfaces/pdf_page_viewer.dart';
import 'package:lucerna/formats/pdf/models/pdf_view_position.dart';

class FakePdfPageViewer implements PdfPageViewer {
  final positionController = StreamController<PdfViewPosition>.broadcast();
  final wheelScrollController = StreamController<WheelScroll>.broadcast();
  final pagesVisited = <int>[];
  final appliedThemes = <ReaderTheme>[];
  final appliedLayouts = <ReaderLayout>[];
  final appliedZooms = <double>[];
  Uint8List? shownDocument;
  PdfViewPosition? shownAt;
  bool isClosed = false;

  @override
  Stream<PdfViewPosition> get positionChanges => positionController.stream;

  @override
  Stream<WheelScroll> get wheelScrolls => wheelScrollController.stream;

  @override
  void show(
    Uint8List documentBytes, {
    required String documentName,
    required PdfViewPosition startAt,
  }) {
    shownDocument = documentBytes;
    shownAt = startAt;
  }

  @override
  Future<void> goToPage(int pageIndex) async => pagesVisited.add(pageIndex);

  @override
  void applyTheme(ReaderTheme theme) => appliedThemes.add(theme);

  @override
  void applyLayout(ReaderLayout layout) => appliedLayouts.add(layout);

  @override
  Future<void> zoomTo(double zoom) async => appliedZooms.add(zoom);

  @override
  Widget buildView() => const SizedBox.expand();

  @override
  Future<void> close() async {
    isClosed = true;
    await positionController.close();
    await wheelScrollController.close();
  }
}
