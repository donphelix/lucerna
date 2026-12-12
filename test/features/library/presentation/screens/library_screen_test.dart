import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/library/data/services/book_importer.dart';
import 'package:lucerna/features/library/domain/interfaces/book_repository.dart';
import 'package:lucerna/features/library/domain/models/book_import_result.dart';
import 'package:lucerna/features/library/domain/models/picked_file.dart';
import 'package:lucerna/features/library/library_providers.dart';
import 'package:lucerna/features/library/presentation/controllers/library_shelf.dart';
import 'package:lucerna/features/library/presentation/screens/library_screen.dart';
import 'package:lucerna/features/library/presentation/widgets/book_actions_sheet.dart';
import 'package:lucerna/features/library/presentation/widgets/book_card.dart';
import 'package:lucerna/features/library/presentation/widgets/currently_reading_card.dart';
import 'package:lucerna/features/library/presentation/widgets/finished_book_dialog.dart';
import 'package:lucerna/features/reader/domain/models/reading_pace.dart';
import 'package:lucerna/features/reader/presentation/screens/reader_screen.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/formats/format_providers.dart';
import 'package:lucerna/formats/format_registry.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/fake_book_file_picker.dart';
import '../../../../support/fake_format_support.dart';
import '../../../../support/fake_opened_book_source.dart';
import '../../../../support/fake_reader_adapter.dart';
import '../../../../support/fixed_reading_pace_repository.dart';
import '../../../../support/in_memory_book_repository.dart';
import '../../../../support/in_memory_progress_repository.dart';
import '../../../../support/in_memory_settings_repository.dart';
import '../../../../support/in_memory_book_content_store.dart';

void main() {
  const fifthOfABookAnHour = ReadingPace(bookProgressPerHour: 0.2);

  Book bookNamed(
    String title, {
    double readingProgress = 0,
    double readFraction = 0,
    bool isFavourite = false,
    DateTime? finishedAt,
    DateTime? setAsideAt,
  }) => Book(
    id: title.toLowerCase(),
    title: title,
    author: 'Author of $title',
    formatId: FakeFormatSupport.id,
    addedAt: DateTime(2026),
    readingProgress: readingProgress,
    readFraction: readFraction,
    isFavourite: isFavourite,
    finishedAt: finishedAt,
    setAsideAt: setAsideAt,
  );

  final walden = bookNamed('Walden', readingProgress: 0.3, readFraction: 0.3);
  final emma = bookNamed('Emma');

  late InMemoryBookContentStore store;

  setUp(() => store = InMemoryBookContentStore());

  Future<InMemoryBookRepository> pumpLibrary(
    WidgetTester tester,
    List<Book> initialBooks,
  ) async {
    final books = InMemoryBookRepository(initialBooks);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(books),
          bookContentStoreProvider.overrideWithValue(store),
          progressRepositoryProvider.overrideWithValue(
            InMemoryProgressRepository(),
          ),
          settingsRepositoryProvider.overrideWithValue(
            InMemorySettingsRepository(),
          ),
          readingPaceRepositoryProvider.overrideWithValue(
            const FixedReadingPaceRepository(fifthOfABookAnHour),
          ),
          formatRegistryProvider.overrideWithValue(
            FormatRegistry([FakeFormatSupport(FakeReaderAdapter())]),
          ),
          openedBookSourceProvider.overrideWithValue(FakeOpenedBookSource()),
        ],
        child: const MaterialApp(home: LibraryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return books;
  }

  Future<void> longPress(WidgetTester tester, String title) async {
    await tester.longPress(
      find.ancestor(of: find.text(title), matching: find.byType(BookCard)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openMenu(WidgetTester tester, String title) async {
    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text(title),
          matching: find.byWidgetPredicate(
            (widget) => widget is BookCard || widget is CurrentlyReadingCard,
          ),
        ),
        matching: find.byTooltip(BookActionsSheet.menuTooltip),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> chooseShelf(WidgetTester tester, LibraryShelf shelf) async {
    await tester.tap(find.widgetWithText(ChoiceChip, shelf.label));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the book being read at the top', (tester) async {
    await pumpLibrary(tester, [walden, emma]);

    expect(find.byType(CurrentlyReadingCard), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CurrentlyReadingCard),
        matching: find.text('Walden'),
      ),
      findsOneWidget,
    );
    expect(find.text('30% through · Read 30%'), findsOneWidget);
    expect(find.byType(BookCard), findsOneWidget);
    expect(find.text('Emma'), findsOneWidget);
  });

  testWidgets('shows the time left in the book being read', (tester) async {
    await pumpLibrary(tester, [walden, emma]);

    expect(
      find.text('About 3 h 30 min left · 14 days at your goal'),
      findsOneWidget,
    );
  });

  testWidgets('continues the book being read', (tester) async {
    await pumpLibrary(tester, [walden, emma]);

    await tapText(tester, CurrentlyReadingCard.continueLabel);

    expect(find.byType(ReaderScreen), findsOneWidget);
  });

  testWidgets('shows how much of a book was read, or that it is finished', (
    tester,
  ) async {
    await pumpLibrary(tester, [
      bookNamed(
        'Walden',
        readingProgress: 0.8,
        readFraction: 0.357,
        setAsideAt: DateTime(2026, 11),
      ),
      bookNamed(
        'Emma',
        readingProgress: 1,
        readFraction: 0.95,
        finishedAt: DateTime(2026, 11),
      ),
    ]);

    expect(find.text('Set aside · Read 35%'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BookCard),
        matching: find.text(BookCard.finishedLabel),
      ),
      findsOneWidget,
    );
    expect(find.byType(CurrentlyReadingCard), findsNothing);
  });

  testWidgets('says nothing about reading below 1%', (tester) async {
    await pumpLibrary(tester, [bookNamed('Walden', readFraction: 0.004)]);

    expect(find.textContaining(RegExp(r'Read \d')), findsNothing);
  });

  group('one book at a time', () {
    testWidgets('asks before opening another book', (tester) async {
      await pumpLibrary(tester, [walden, emma]);

      await tapText(tester, 'Emma');

      expect(find.text(LibraryScreen.finishFirstTitle), findsOneWidget);
      expect(
        find.text(LibraryScreen.finishFirstMessage(walden)),
        findsOneWidget,
      );
    });

    testWidgets('keeps reading the current book', (tester) async {
      final books = await pumpLibrary(tester, [walden, emma]);

      await tapText(tester, 'Emma');
      await tapText(tester, LibraryScreen.keepReadingLabel);

      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(
        tester.widget<ReaderScreen>(find.byType(ReaderScreen)).book.id,
        'walden',
      );
      expect((await books.findById('walden'))!.isSetAside, isFalse);
    });

    testWidgets('switching sets the current book aside', (tester) async {
      final books = await pumpLibrary(tester, [walden, emma]);

      await tapText(tester, 'Emma');
      await tapText(tester, LibraryScreen.switchBooksLabel);

      expect(
        tester.widget<ReaderScreen>(find.byType(ReaderScreen)).book.id,
        'emma',
      );
      expect((await books.findById('walden'))!.isSetAside, isTrue);
    });

    testWidgets('opens a finished book without asking', (tester) async {
      await pumpLibrary(tester, [
        walden,
        bookNamed('Emma', finishedAt: DateTime(2026, 11)),
      ]);

      await tapText(tester, 'Emma');

      expect(find.text(LibraryScreen.finishFirstTitle), findsNothing);
      expect(find.byType(ReaderScreen), findsOneWidget);
    });

    testWidgets('takes up a set-aside book again when it is opened', (
      tester,
    ) async {
      final books = await pumpLibrary(tester, [
        bookNamed('Walden', readingProgress: 0.3, setAsideAt: DateTime(2026)),
      ]);

      await tapText(tester, 'Walden');

      expect(find.byType(ReaderScreen), findsOneWidget);
      expect((await books.findById('walden'))!.isSetAside, isFalse);
    });

    testWidgets('sets a book aside from its menu', (tester) async {
      final books = await pumpLibrary(tester, [
        walden,
        bookNamed('Emma', readingProgress: 0.1),
      ]);

      await longPress(tester, 'Emma');
      await tapText(tester, BookActionsSheet.setAsideLabel);

      expect((await books.findById('emma'))!.isSetAside, isTrue);
      expect(find.text(BookCard.setAsideStatus), findsOneWidget);
    });
  });

  group('shelves', () {
    final finishedEmma = bookNamed(
      'Emma',
      readingProgress: 1,
      finishedAt: DateTime(2026, 11),
    );
    final favouriteDracula = bookNamed('Dracula', isFavourite: true);

    testWidgets('shows only favourites on the favourites shelf', (
      tester,
    ) async {
      await pumpLibrary(tester, [walden, finishedEmma, favouriteDracula]);

      await chooseShelf(tester, LibraryShelf.favourites);

      expect(find.text('Dracula'), findsOneWidget);
      expect(find.text('Emma'), findsNothing);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
    });

    testWidgets('shows only finished books on the finished shelf', (
      tester,
    ) async {
      await pumpLibrary(tester, [walden, finishedEmma, favouriteDracula]);

      await chooseShelf(tester, LibraryShelf.finished);

      expect(find.text('Emma'), findsOneWidget);
      expect(find.text('Dracula'), findsNothing);
      expect(find.byType(CurrentlyReadingCard), findsNothing);
    });

    testWidgets('says when a shelf is empty', (tester) async {
      await pumpLibrary(tester, [walden]);

      await chooseShelf(tester, LibraryShelf.finished);

      expect(find.text(LibraryShelf.finished.emptyMessage), findsOneWidget);
    });

    testWidgets('adds and removes a favourite from the book menu', (
      tester,
    ) async {
      final books = await pumpLibrary(tester, [walden, emma]);

      await longPress(tester, 'Emma');
      await tapText(tester, BookActionsSheet.addFavouriteLabel);

      expect((await books.findById('emma'))!.isFavourite, isTrue);
      expect(find.byIcon(Icons.favorite), findsOneWidget);

      await longPress(tester, 'Emma');
      await tapText(tester, BookActionsSheet.removeFavouriteLabel);

      expect((await books.findById('emma'))!.isFavourite, isFalse);
    });

    testWidgets('adds a favourite with the menu button', (tester) async {
      final books = await pumpLibrary(tester, [walden, emma]);

      await openMenu(tester, 'Emma');
      await tapText(tester, BookActionsSheet.addFavouriteLabel);

      expect((await books.findById('emma'))!.isFavourite, isTrue);
    });

    testWidgets('marks the book being read as finished from its menu', (
      tester,
    ) async {
      final books = await pumpLibrary(tester, [walden, emma]);

      await openMenu(tester, 'Walden');
      await tapText(tester, BookActionsSheet.markFinishedLabel);

      expect((await books.findById('walden'))!.isFinished, isTrue);
      expect(find.text(FinishedBookDialog.title), findsOneWidget);

      await tapText(tester, FinishedBookDialog.doneLabel);

      expect(find.byType(CurrentlyReadingCard), findsNothing);
      expect(
        find.descendant(
          of: find.byType(BookCard),
          matching: find.text(BookCard.finishedLabel),
        ),
        findsOneWidget,
      );
    });

    testWidgets('marks a finished book as not finished', (tester) async {
      final books = await pumpLibrary(tester, [walden, finishedEmma]);

      await openMenu(tester, 'Emma');
      await tapText(tester, BookActionsSheet.markUnfinishedLabel);

      expect((await books.findById('emma'))!.isFinished, isFalse);
      expect(find.text(FinishedBookDialog.title), findsNothing);
    });
  });

  test('says when a book reached at the end was skimmed', () {
    final skimmedBook = bookNamed(
      'Walden',
      readingProgress: 1,
      readFraction: 0.35,
    );

    expect(
      LibraryScreen.reachedEndUnreadMessage(skimmedBook),
      'You reached the end of "Walden", but only 35% of it was read at a '
      'reading pace. Go back to the parts you skipped, or mark it finished '
      'if you read it elsewhere.',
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
    final books = await pumpLibrary(tester, [emma]);

    await longPress(tester, 'Emma');
    await tapText(tester, BookActionsSheet.removeLabel);
    await tapText(tester, BookActionsSheet.removeLabel);

    expect(await books.getAll(), isEmpty);
    expect(store.deletedBookIds, ['emma']);
    expect(find.text(LibraryScreen.emptyMessage), findsOneWidget);
  });

  testWidgets('keeps a book when removal is cancelled', (tester) async {
    final books = await pumpLibrary(tester, [emma]);

    await longPress(tester, 'Emma');
    await tapText(tester, BookActionsSheet.removeLabel);
    await tapText(tester, BookActionsSheet.cancelLabel);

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
            bookContentStoreProvider.overrideWithValue(store),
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
    : super(FormatRegistry(const []), InMemoryBookContentStore(), books);

  final BookImportResult _result;

  @override
  Future<BookImportResult> importBook(
    Uint8List fileBytes, {
    required String fileName,
  }) async => _result;
}
