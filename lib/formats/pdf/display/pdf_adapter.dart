import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'package:lucerna/core/books/interfaces/book_content_store.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/formats/interfaces/base_reader_adapter.dart';
import 'package:lucerna/formats/interfaces/has_page_numbers.dart';
import 'package:lucerna/formats/interfaces/has_table_of_contents.dart';
import 'package:lucerna/formats/interfaces/layout_changeable.dart';
import 'package:lucerna/formats/interfaces/reports_wheel_scrolls.dart';
import 'package:lucerna/formats/interfaces/themable.dart';
import 'package:lucerna/formats/interfaces/zoomable.dart';
import 'package:lucerna/formats/models/chapter_page.dart';
import 'package:lucerna/formats/models/locator.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';
import 'package:lucerna/formats/models/wheel_scroll.dart';
import 'package:lucerna/formats/pdf/interfaces/pdf_page_viewer.dart';
import 'package:lucerna/formats/pdf/models/pdf_view_position.dart';
import 'package:lucerna/formats/pdf/parsing/pdf_book_index.dart';
import 'package:lucerna/formats/pdf/parsing/pdf_parser.dart';

class PdfAdapter extends BaseReaderAdapter
    implements
        HasTableOfContents,
        HasPageNumbers,
        Themable,
        LayoutChangeable,
        Zoomable,
        ReportsWheelScrolls {
  PdfAdapter(this._store, this._viewer);

  static const _firstPageIndex = 0;
  static const _pageStart = 0.0;

  final BookContentStore _store;
  final PdfPageViewer _viewer;

  late final String _bookId;
  late final PdfBookIndex _index;
  final _chapterPageChanges = StreamController<ChapterPage>.broadcast();
  StreamSubscription<PdfViewPosition>? _viewerSubscription;
  int _pageIndex = _firstPageIndex;

  @override
  List<TableOfContentsEntry> get tableOfContents => _index.tableOfContents;

  @override
  Stream<ChapterPage> get chapterPageChanges => _chapterPageChanges.stream;

  @override
  Stream<WheelScroll> get wheelScrolls => _viewer.wheelScrolls;

  @override
  Future<void> onOpen(Book book, Locator? startAt) async {
    _bookId = book.id;
    final BookFiles bookFiles = BookFiles(_store, book.id);
    _index = await PdfBookIndex.load(bookFiles);
    final Uint8List? documentBytes = await bookFiles.read(
      PdfParser.documentPath,
    );
    if (documentBytes == null) {
      throw const FormatException('This book has no PDF file.');
    }
    _pageIndex = _clampedPageIndex(startAt?.chapterIndex ?? _firstPageIndex);
    _viewerSubscription = _viewer.positionChanges.listen(_onViewerMoved);
    _viewer.show(
      documentBytes,
      documentName: book.id,
      startAt: PdfViewPosition(
        pageIndex: _pageIndex,
        pageProgression: startAt?.chapterProgression ?? _pageStart,
        documentProgression: startAt?.bookProgression ?? _pageStart,
      ),
    );
  }

  @override
  Future<void> onNextPage() async {
    if (_pageIndex < _index.lastPageIndex) {
      await _viewer.goToPage(_pageIndex + 1);
    }
  }

  @override
  Future<void> onPreviousPage() async {
    if (_pageIndex > _firstPageIndex) {
      await _viewer.goToPage(_pageIndex - 1);
    }
  }

  @override
  Future<void> goToChapter(int chapterIndex) =>
      whenOpen(() => _viewer.goToPage(_clampedPageIndex(chapterIndex)));

  @override
  Future<void> applyTheme(ReaderTheme theme) async => _viewer.applyTheme(theme);

  @override
  Future<void> applyLayout(ReaderLayout layout) async =>
      _viewer.applyLayout(layout);

  @override
  Future<void> zoomTo(double zoom) => _viewer.zoomTo(zoom);

  @override
  Widget buildView() => _viewer.buildView();

  @override
  Future<void> onClose() async {
    await _viewerSubscription?.cancel();
    await _chapterPageChanges.close();
    await _viewer.close();
  }

  int _clampedPageIndex(int pageIndex) =>
      pageIndex.clamp(_firstPageIndex, _index.lastPageIndex);

  void _onViewerMoved(PdfViewPosition position) {
    _pageIndex = _clampedPageIndex(position.pageIndex);
    reportPosition(
      Locator(
        bookId: _bookId,
        chapterIndex: _pageIndex,
        chapterProgression: position.pageProgression,
        bookProgression: position.documentProgression,
        chapterWords: _index.wordsAt(_pageIndex, position.pageProgression),
      ),
    );
    if (!_chapterPageChanges.isClosed) {
      _chapterPageChanges.add(
        ChapterPage(number: _pageIndex + 1, count: _index.pageCount),
      );
    }
  }
}
