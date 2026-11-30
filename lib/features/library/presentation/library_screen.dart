import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/book.dart';
import 'package:lucerna/core/widgets/empty_state.dart';
import 'package:lucerna/features/library/domain/book_import_exception.dart';
import 'package:lucerna/features/library/domain/book_import_result.dart';
import 'package:lucerna/features/library/presentation/books_closed_at_end.dart';
import 'package:lucerna/features/library/presentation/library_controller.dart';
import 'package:lucerna/features/library/presentation/opened_book_imports.dart';
import 'package:lucerna/features/library/presentation/widgets/book_card.dart';
import 'package:lucerna/features/reader/presentation/reader_screen.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  static const title = 'Library';
  static const addBookLabel = 'Add book';
  static const emptyMessage = 'No books yet';
  static const emptyHint = 'Tap "$addBookLabel" to import an EPUB.';
  static const loadFailedMessage = 'Could not load your books.';
  static const importFailedMessage = 'Could not import this book.';

  static String alreadyInLibraryMessage(Book book) =>
      '"${book.title}" is already in your library, so it opened where you '
      'left off.';

  static String finishedMessage(Book book) =>
      'You finished "${book.title}". Well done!';

  static String reachedEndUnreadMessage(Book book) =>
      'You reached the end of "${book.title}", but only '
      '${(book.readFraction * _percent).floor()}% of it was read at a reading '
      'pace. Go back to the parts you skipped to finish it.';

  static const _percent = 100;

  static Future<void> openBook(BuildContext context, Book book) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => ReaderScreen(book: book)));

  static const _gridPadding = EdgeInsets.all(16);
  static const _gridSpacing = 16.0;
  static const _maximumCardWidth = 160.0;
  static const _cardAspectRatio = 0.55;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryControllerProvider);
    final controller = ref.read(libraryControllerProvider.notifier);
    ref.listen(
      openedBookImportsProvider,
      (_, openedBookImport) => _showOpenedBook(context, openedBookImport),
    );
    ref.listen(booksClosedAtEndProvider, (_, closedBook) {
      if (closedBook case AsyncData(value: final book)) {
        _showMessage(
          context,
          book.isFinished
              ? finishedMessage(book)
              : reachedEndUnreadMessage(book),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text(title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _importFromDevice(context, controller),
        icon: const Icon(Icons.add),
        label: const Text(addBookLabel),
      ),
      body: switch (library) {
        AsyncData(value: final books) when books.isEmpty => const EmptyState(
          icon: Icons.auto_stories_outlined,
          message: emptyMessage,
          hint: emptyHint,
        ),
        AsyncData(value: final books) => _BookGrid(
          books: books,
          onRemove: controller.remove,
        ),
        AsyncError() => const EmptyState(
          icon: Icons.error_outline,
          message: loadFailedMessage,
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  static Future<void> _importFromDevice(
    BuildContext context,
    LibraryController controller,
  ) async {
    try {
      final importResult = await controller.importFromDevice();
      if (importResult == null || !context.mounted) return;
      await _openImportedBook(context, importResult);
    } on Exception catch (importFailure) {
      if (context.mounted) _showImportFailure(context, importFailure);
    }
  }

  static Future<void> _showOpenedBook(
    BuildContext context,
    AsyncValue<BookImportResult> openedBookImport,
  ) async {
    switch (openedBookImport) {
      case AsyncData(value: final importResult):
        Navigator.of(context).popUntil((route) => route.isFirst);
        await _openImportedBook(context, importResult);
      case AsyncError(error: final Exception importFailure):
        _showImportFailure(context, importFailure);
      default:
    }
  }

  static Future<void> _openImportedBook(
    BuildContext context,
    BookImportResult importResult,
  ) {
    if (importResult.wasAlreadyInLibrary) {
      _showMessage(context, alreadyInLibraryMessage(importResult.book));
    }
    return openBook(context, importResult.book);
  }

  static void _showImportFailure(BuildContext context, Exception failure) =>
      _showMessage(
        context,
        failure is BookImportException ? failure.message : importFailedMessage,
      );

  static void _showMessage(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
}

class _BookGrid extends StatelessWidget {
  const _BookGrid({required this.books, required this.onRemove});

  final List<Book> books;
  final ValueChanged<Book> onRemove;

  @override
  Widget build(BuildContext context) => GridView.builder(
    padding: LibraryScreen._gridPadding,
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: LibraryScreen._maximumCardWidth,
      childAspectRatio: LibraryScreen._cardAspectRatio,
      crossAxisSpacing: LibraryScreen._gridSpacing,
      mainAxisSpacing: LibraryScreen._gridSpacing,
    ),
    itemCount: books.length,
    itemBuilder: (context, bookIndex) {
      final book = books[bookIndex];
      return BookCard(
        book: book,
        onOpen: () => LibraryScreen.openBook(context, book),
        onRemove: () => onRemove(book),
      );
    },
  );
}
