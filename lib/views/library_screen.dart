import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/library_controller.dart';
import '../models/book.dart';
import '../models/book_import_exception.dart';
import '../models/book_import_result.dart';
import 'reader_screen.dart';
import 'widgets/book_card.dart';
import 'widgets/empty_state.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  static const title = 'Library';
  static const addBookLabel = 'Add book';
  static const emptyMessage = 'No books yet';
  static const emptyHint = 'Tap "$addBookLabel" to import an EPUB.';
  static const loadFailedMessage = 'Could not load your books.';
  static const importFailedMessage = 'Could not import this book.';

  static const _gridPadding = EdgeInsets.all(16);
  static const _gridSpacing = 16.0;
  static const _maximumCardWidth = 160.0;
  static const _cardAspectRatio = 0.55;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryControllerProvider);
    final controller = ref.read(libraryControllerProvider.notifier);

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
    final messenger = ScaffoldMessenger.of(context);
    void showMessage(String message) =>
        messenger.showSnackBar(SnackBar(content: Text(message)));

    try {
      final importResult = await controller.importFromDevice();
      if (importResult != null) showMessage(_importedMessage(importResult));
    } on BookImportException catch (importFailure) {
      showMessage(importFailure.message);
    } on Exception {
      showMessage(importFailedMessage);
    }
  }

  static String _importedMessage(BookImportResult importResult) =>
      importResult.wasAlreadyInLibrary
      ? '"${importResult.book.title}" is already in your library.'
      : 'Added "${importResult.book.title}".';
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
        onOpen: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ReaderScreen(book: book)),
        ),
        onRemove: () => onRemove(book),
      );
    },
  );
}
