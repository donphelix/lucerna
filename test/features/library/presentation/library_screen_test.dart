import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/library/data/book_importer.dart';
import 'package:lucerna/features/library/domain/book_import_result.dart';
import 'package:lucerna/features/library/domain/book_repository.dart';
import 'package:lucerna/features/library/domain/picked_file.dart';
import 'package:lucerna/features/library/library_providers.dart';
import 'package:lucerna/features/library/presentation/library_screen.dart';
import 'package:lucerna/features/library/presentation/widgets/book_card.dart';
import 'package:lucerna/features/reader/presentation/reader_screen.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/formats/format_providers.dart';
import 'package:lucerna/formats/format_registry.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_book_file_picker.dart';
import '../../../support/fake_format_support.dart';
import '../../../support/fake_opened_book_source.dart';
import '../../../support/fake_reader_adapter.dart';
import '../../../support/in_memory_book_repository.dart';
import '../../../support/in_memory_progress_repository.dart';
import '../../../support/in_memory_settings_repository.dart';
import '../../../support/recording_book_storage.dart';

void main() {
  final walden = Book(
    id: 'walden',
    title: 'Walden',
    author: 'Henry David Thoreau',
    formatId: 'epub',
    addedAt: DateTime(2026),
    readingProgress: 0.3,
  );

  late RecordingBookStorage storage;

  setUp(() => storage = RecordingBookStorage());

  Future<InMemoryBookRepository> pumpLibrary(
    WidgetTester tester,
    List<Book> initialBooks,
  ) async {
    final books = InMemoryBookRepository(initialBooks);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(books),
          bookStorageProvider.overrideWithValue(storage),
          progressRepositoryProvider.overrideWithValue(
            InMemoryProgressRepository(),
          ),
          settingsRepositoryProvider.overrideWithValue(
            InMemorySettingsRepository(),
          ),
        ],
        child: const MaterialApp(home: LibraryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return books;
  }

  testWidgets('shows each book with its title, author and progress', (
    tester,
  ) async {
    await pumpLibrary(tester, [walden]);

    expect(find.text('Walden'), findsOneWidget);
    expect(find.text('Henry David Thoreau'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.3,
    );
    expect(find.byIcon(Icons.menu_book), findsOneWidget);
  });

  testWidgets('shows how much of a book was read, or that it is finished', (
    tester,
  ) async {
    await pumpLibrary(tester, [
      Book(
        id: 'walden',
        title: 'Walden',
        author: 'Henry David Thoreau',
        formatId: 'epub',
        addedAt: DateTime(2026),
        readingProgress: 0.8,
        readFraction: 0.357,
      ),
      Book(
        id: 'emma',
        title: 'Emma',
        author: 'Jane Austen',
        formatId: 'epub',
        addedAt: DateTime(2026),
        readingProgress: 1,
        readFraction: 0.95,
      ),
    ]);

    expect(find.text('Read 35%'), findsOneWidget);
    expect(find.text(BookCard.finishedLabel), findsOneWidget);
  });

  testWidgets('says nothing about reading below 1%', (tester) async {
    await pumpLibrary(tester, [
      Book(
        id: 'walden',
        title: 'Walden',
        author: 'Henry David Thoreau',
        formatId: 'epub',
        addedAt: DateTime(2026),
        readFraction: 0.004,
      ),
    ]);

    expect(find.textContaining('Read'), findsNothing);
  });

  test('says whether a book reached at the end was read or skimmed', () {
    final skimmedBook = Book(
      id: 'walden',
      title: 'Walden',
      author: 'Henry David Thoreau',
      formatId: 'epub',
      addedAt: DateTime(2026),
      readingProgress: 1,
      readFraction: 0.35,
    );

    expect(
      LibraryScreen.reachedEndUnreadMessage(skimmedBook),
      'You reached the end of "Walden", but only 35% of it was read at a '
      'reading pace. Go back to the parts you skipped to finish it.',
    );
    expect(
      LibraryScreen.finishedMessage(skimmedBook),
      'You finished "Walden". Well done!',
    );
  });

  testWidgets('shows a hint when the library is empty', (tester) async {
    await pumpLibrary(tester, []);

    expect(find.text(LibraryScreen.emptyMessage), findsOneWidget);
    expect(find.text(LibraryScreen.addBookLabel), findsOneWidget);
  });

  testWidgets('removes a book after a long press and confirmation', (
    tester,
  ) async {
    final books = await pumpLibrary(tester, [walden]);

    await tester.longPress(find.byType(BookCard));
    await tester.pumpAndSettle();
    await tester.tap(find.text(BookCard.removeLabel));
    await tester.pumpAndSettle();

    expect(await books.getAll(), isEmpty);
    expect(storage.deletedBookIds, ['walden']);
    expect(find.text(LibraryScreen.emptyMessage), findsOneWidget);
  });

  testWidgets('keeps a book when removal is cancelled', (tester) async {
    final books = await pumpLibrary(tester, [walden]);

    await tester.longPress(find.byType(BookCard));
    await tester.pumpAndSettle();
    await tester.tap(find.text(BookCard.cancelLabel));
    await tester.pumpAndSettle();

    expect(await books.getAll(), hasLength(1));
  });

  group('adding a book', () {
    final pickedBook = Book(
      id: 'picked',
      title: 'Walden',
      author: 'Henry David Thoreau',
      formatId: FakeFormatSupport.id,
      addedAt: DateTime(2026),
    );

    late FakeOpenedBookSource openedBookSource;

    Future<void> pumpLibraryForAdding(
      WidgetTester tester, {
      required bool wasAlreadyInLibrary,
    }) async {
      final books = InMemoryBookRepository();
      openedBookSource = FakeOpenedBookSource();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bookRepositoryProvider.overrideWithValue(books),
            bookStorageProvider.overrideWithValue(storage),
            progressRepositoryProvider.overrideWithValue(
              InMemoryProgressRepository(),
            ),
            settingsRepositoryProvider.overrideWithValue(
              InMemorySettingsRepository(),
            ),
            formatRegistryProvider.overrideWithValue(
              FormatRegistry([FakeFormatSupport(FakeReaderAdapter())]),
            ),
            bookFilePickerProvider.overrideWithValue(
              FakeBookFilePicker(
                PickedFile(name: 'walden.epub', bytes: Uint8List(0)),
              ),
            ),
            openedBookSourceProvider.overrideWithValue(openedBookSource),
            bookImporterProvider.overrideWithValue(
              _ImporterReturning(
                BookImportResult(
                  book: pickedBook,
                  wasAlreadyInLibrary: wasAlreadyInLibrary,
                ),
                books,
              ),
            ),
          ],
          child: const MaterialApp(home: LibraryScreen()),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> addBook(
      WidgetTester tester, {
      required bool wasAlreadyInLibrary,
    }) async {
      await pumpLibraryForAdding(
        tester,
        wasAlreadyInLibrary: wasAlreadyInLibrary,
      );
      await tester.tap(find.text(LibraryScreen.addBookLabel));
      await tester.pumpAndSettle();
    }

    testWidgets('opens a book opened from another app', (tester) async {
      await pumpLibraryForAdding(tester, wasAlreadyInLibrary: false);

      openedBookSource.open(
        PickedFile(name: 'walden.epub', bytes: Uint8List(0)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ReaderScreen), findsOneWidget);
    });

    testWidgets('says so when a book from another app cannot be read', (
      tester,
    ) async {
      await pumpLibraryForAdding(tester, wasAlreadyInLibrary: false);

      openedBookSource.failToRead(Exception('unreadable'));
      await tester.pumpAndSettle();

      expect(find.byType(ReaderScreen), findsNothing);
      expect(find.text(LibraryScreen.importFailedMessage), findsOneWidget);
    });

    testWidgets('opens a newly added book straight away', (tester) async {
      await addBook(tester, wasAlreadyInLibrary: false);

      expect(find.byType(ReaderScreen), findsOneWidget);
    });

    testWidgets('opens a book already in the library and says so', (
      tester,
    ) async {
      await addBook(tester, wasAlreadyInLibrary: true);

      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(
        find.text(LibraryScreen.alreadyInLibraryMessage(pickedBook)),
        findsOneWidget,
      );
    });
  });
}

class _ImporterReturning extends BookImporter {
  _ImporterReturning(this._result, BookRepository books)
    : super(FormatRegistry(const []), RecordingBookStorage(), books);

  final BookImportResult _result;

  @override
  Future<BookImportResult> importBook(
    Uint8List fileBytes, {
    required String fileName,
  }) async => _result;
}
