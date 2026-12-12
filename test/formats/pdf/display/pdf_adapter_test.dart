import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/formats/models/chapter_page.dart';
import 'package:lucerna/formats/models/locator.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';
import 'package:lucerna/formats/pdf/display/pdf_adapter.dart';
import 'package:lucerna/formats/pdf/models/pdf_view_position.dart';
import 'package:lucerna/formats/pdf/parsing/pdf_book_index.dart';
import 'package:lucerna/formats/pdf/parsing/pdf_parser.dart';

import '../../../support/fake_pdf_page_viewer.dart';
import '../../../support/in_memory_book_content_store.dart';

void main() {
  final Book book = Book(
    id: 'walden',
    title: 'Walden',
    author: 'Henry David Thoreau',
    formatId: 'pdf',
    addedAt: DateTime(2026),
  );
  final Uint8List documentBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46]);
  late InMemoryBookContentStore store;
  late FakePdfPageViewer viewer;
  late PdfAdapter adapter;

  Future<void> storeBook({
    List<int> wordsPerPage = const [100, 200, 300, 400],
  }) async {
    final BookFiles bookFiles = BookFiles(store, book.id);
    await bookFiles.write(PdfParser.documentPath, documentBytes);
    await PdfBookIndex(
      wordsPerPage: wordsPerPage,
      tableOfContents: const [
        TableOfContentsEntry(title: 'Economy', chapterIndex: 0),
        TableOfContentsEntry(title: 'Solitude', chapterIndex: 2),
      ],
    ).save(bookFiles);
  }

  Future<Locator> moveViewerTo(PdfViewPosition position) async {
    final Future<Locator> reported = adapter.positionChanges.first;
    viewer.positionController.add(position);
    return reported;
  }

  setUp(() {
    store = InMemoryBookContentStore();
    viewer = FakePdfPageViewer();
    adapter = PdfAdapter(store, viewer);
  });

  tearDown(() => adapter.close());

  test('shows the stored PDF at the saved page and place', () async {
    await storeBook();

    await adapter.open(
      book,
      startAt: const Locator(
        bookId: 'walden',
        chapterIndex: 2,
        chapterProgression: 0.4,
        bookProgression: 0.6,
      ),
    );

    expect(viewer.shownDocument, documentBytes);
    expect(viewer.shownAt?.pageIndex, 2);
    expect(viewer.shownAt?.pageProgression, 0.4);
  });

  test('starts at the first page of a new book', () async {
    await storeBook();

    await adapter.open(book);

    expect(viewer.shownAt?.pageIndex, 0);
    expect(viewer.shownAt?.pageProgression, 0);
  });

  test('reports the page, the place in the book and words read', () async {
    await storeBook();
    await adapter.open(book);
    final Future<ChapterPage> chapterPage = adapter.chapterPageChanges.first;

    final Locator locator = await moveViewerTo(
      const PdfViewPosition(
        pageIndex: 1,
        pageProgression: 0.5,
        documentProgression: 0.375,
      ),
    );

    expect(locator.bookId, 'walden');
    expect(locator.chapterIndex, 1);
    expect(locator.chapterProgression, 0.5);
    expect(locator.bookProgression, 0.375);
    expect(locator.chapterWords?.wordsBeforePosition, 100);
    expect(locator.chapterWords?.wordCount, 200);
    expect(await chapterPage, const ChapterPage(number: 2, count: 4));
  });

  test('a scanned PDF has no word counts', () async {
    await storeBook(wordsPerPage: const [0, 0]);
    await adapter.open(book);

    final Locator locator = await moveViewerTo(
      const PdfViewPosition(
        pageIndex: 1,
        pageProgression: 1,
        documentProgression: 1,
      ),
    );

    expect(locator.chapterWords, isNull);
  });

  test('turns pages from the current one and stops at the ends', () async {
    await storeBook();
    await adapter.open(book);

    await adapter.previousPage();
    await adapter.nextPage();
    await moveViewerTo(
      const PdfViewPosition(
        pageIndex: 3,
        pageProgression: 1,
        documentProgression: 1,
      ),
    );
    await adapter.nextPage();
    await adapter.previousPage();

    expect(viewer.pagesVisited, [1, 2]);
  });

  test('offers the outline as contents and goes to its pages', () async {
    await storeBook();
    await adapter.open(book);

    await adapter.goToChapter(2);
    await adapter.goToChapter(40);

    expect(adapter.tableOfContents.map((entry) => entry.title), [
      'Economy',
      'Solitude',
    ]);
    expect(viewer.pagesVisited, [2, 3]);
  });

  test('passes the theme, page turning and zoom to the viewer', () async {
    await adapter.applyTheme(ReaderTheme.night);
    await adapter.applyLayout(ReaderLayout.scrolled);
    await adapter.zoomTo(1.5);

    expect(viewer.appliedThemes, [ReaderTheme.night]);
    expect(viewer.appliedLayouts, [ReaderLayout.scrolled]);
    expect(viewer.appliedZooms, [1.5]);
  });

  test('fails to open a book whose PDF is missing', () async {
    await PdfBookIndex(wordsPerPage: const [1])
        .save(BookFiles(store, 'walden'));

    await expectLater(adapter.open(book), throwsFormatException);
  });

  test('closes the viewer', () async {
    await storeBook();
    await adapter.open(book);

    await adapter.close();

    expect(viewer.isClosed, isTrue);
  });
}
