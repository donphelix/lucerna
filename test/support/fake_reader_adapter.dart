import 'dart:async';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/formats/interfaces/has_page_numbers.dart';
import 'package:lucerna/formats/interfaces/has_table_of_contents.dart';
import 'package:lucerna/formats/interfaces/layout_changeable.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';
import 'package:lucerna/formats/interfaces/reports_page_clicks.dart';
import 'package:lucerna/formats/interfaces/reports_wheel_scrolls.dart';
import 'package:lucerna/formats/interfaces/restylable.dart';
import 'package:lucerna/formats/interfaces/themable.dart';
import 'package:lucerna/formats/interfaces/zoomable.dart';
import 'package:lucerna/formats/models/chapter_page.dart';
import 'package:lucerna/formats/models/locator.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';
import 'package:lucerna/formats/models/wheel_scroll.dart';
import 'package:material_ui/material_ui.dart';

class FakeReaderAdapter extends FakeFixedLayoutReaderAdapter
    implements Restylable, ReportsPageClicks, ReportsWheelScrolls {
  FakeReaderAdapter({super.openFailure, super.tableOfContents});

  final appliedSettings = <ReaderSettings>[];
  final clickController = StreamController<double>.broadcast();
  final wheelScrollController = StreamController<WheelScroll>.broadcast();

  @override
  Stream<double> get clicksAcrossPage => clickController.stream;

  @override
  Stream<WheelScroll> get wheelScrolls => wheelScrollController.stream;

  @override
  Future<void> applySettings(ReaderSettings settings) async =>
      appliedSettings.add(settings);
}

class FakeZoomableReaderAdapter extends FakeFixedLayoutReaderAdapter
    implements LayoutChangeable, Zoomable, ReportsWheelScrolls {
  FakeZoomableReaderAdapter();

  final appliedLayouts = <ReaderLayout>[];
  final wheelScrollController = StreamController<WheelScroll>.broadcast();
  final appliedZooms = <double>[];

  @override
  Stream<WheelScroll> get wheelScrolls => wheelScrollController.stream;

  @override
  Future<void> applyLayout(ReaderLayout layout) async =>
      appliedLayouts.add(layout);

  @override
  Future<void> zoomTo(double zoom) async => appliedZooms.add(zoom);
}

class FakeFixedLayoutReaderAdapter
    implements ReaderAdapter, HasTableOfContents, HasPageNumbers, Themable {
  FakeFixedLayoutReaderAdapter({
    this.openFailure,
    this.tableOfContents = const [],
  });

  static const pageKey = Key('fake-reader-page');

  final Exception? openFailure;
  @override
  final List<TableOfContentsEntry> tableOfContents;

  final positionController = StreamController<Locator>.broadcast();
  final chapterPageController = StreamController<ChapterPage>.broadcast();
  final calls = <String>[];
  final appliedThemes = <ReaderTheme>[];
  Book? openedBook;
  Locator? openedAt;
  bool isClosed = false;

  @override
  Future<void> open(Book book, {Locator? startAt}) async {
    calls.add('open');
    if (openFailure case final failure?) {
      throw failure;
    }
    openedBook = book;
    openedAt = startAt;
  }

  @override
  Future<void> nextPage() async => calls.add('next');

  @override
  Future<void> previousPage() async => calls.add('previous');

  @override
  Future<void> goToChapter(int chapterIndex) async =>
      calls.add('chapter $chapterIndex');

  @override
  Future<void> applyTheme(ReaderTheme theme) async => appliedThemes.add(theme);

  @override
  Stream<Locator> get positionChanges => positionController.stream;

  @override
  Stream<ChapterPage> get chapterPageChanges => chapterPageController.stream;

  @override
  Widget buildView() => const SizedBox.expand(key: pageKey);

  @override
  Future<void> close() async {
    calls.add('close');
    isClosed = true;
  }
}
