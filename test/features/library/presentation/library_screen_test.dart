import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/library/library_providers.dart';
import 'package:lucerna/features/library/presentation/library_screen.dart';
import 'package:lucerna/features/library/presentation/widgets/book_card.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/in_memory_progress_repository.dart';
import '../../../support/in_memory_book_repository.dart';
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
}
