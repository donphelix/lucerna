import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/widgets/centred_content.dart';
import 'package:lucerna/core/widgets/empty_state.dart';
import 'package:lucerna/features/library/domain/exceptions/book_import_exception.dart';
import 'package:lucerna/features/library/domain/logic/current_book.dart';
import 'package:lucerna/features/library/domain/models/book_import_result.dart';
import 'package:lucerna/features/library/presentation/controllers/books_closed_at_end.dart';
import 'package:lucerna/features/library/presentation/controllers/library_controller.dart';
import 'package:lucerna/features/library/presentation/controllers/library_shelf.dart';
import 'package:lucerna/features/library/presentation/controllers/opened_book_imports.dart';
import 'package:lucerna/features/library/presentation/widgets/book_actions_sheet.dart';
import 'package:lucerna/features/library/presentation/widgets/book_card.dart';
import 'package:lucerna/features/library/presentation/widgets/currently_reading_card.dart';
import 'package:lucerna/features/library/presentation/widgets/finished_book_dialog.dart';
import 'package:lucerna/features/reader/domain/logic/time_left_estimator.dart';
import 'package:lucerna/features/reader/presentation/screens/reader_screen.dart';
import 'package:lucerna/features/reader/reader_providers.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  static const title = 'Library';
  static const addBookLabel = 'Add book';
  static const emptyMessage = 'No books yet';
  static const emptyHint = 'Tap "$addBookLabel" to import an EPUB.';
  static const loadFailedMessage = 'Could not load your books.';
  static const importFailedMessage = 'Could not import this book.';
  static const finishFirstTitle = 'Finish it first?';
  static const keepReadingLabel = 'Keep reading';
  static const switchBooksLabel = 'Switch books';
  static const markFinishedActionLabel = 'Mark finished';

  static String alreadyInLibraryMessage(Book book) =>
      '"${book.title}" is already in your library, so it opened where you '
      'left off.';

  static String reachedEndUnreadMessage(Book book) =>
      'You reached the end of "${book.title}", but only '
      '${_percentOf(book.readFraction)}% of it was read at a reading '
      'pace. Go back to the parts you skipped, or mark it finished if you '
      'read it elsewhere.';

  static String finishFirstMessage(Book currentBook) =>
      'You\'re ${_percentOf(currentBook.readingProgress)}% through '
      '"${currentBook.title}". Reading one book at a time helps you finish '
      'it. Switching sets it aside until you open it again.';

  static int _percentOf(double fraction) => (fraction * _percent).floor();

  static const _percent = 100;
  static const maximumContentWidth = 1120.0;
  static const _contentPadding = EdgeInsets.symmetric(horizontal: 16);
  static const _gridVerticalPadding = EdgeInsets.symmetric(vertical: 16);
  static const _shelfSpacing = 8.0;
  static const _gridSpacing = 16.0;
  static const _maximumCardWidth = 160.0;
  static const _cardAspectRatio = 0.5;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  LibraryShelf _shelf = LibraryShelf.all;

  LibraryController get _controller =>
      ref.read(libraryControllerProvider.notifier);

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(libraryControllerProvider);
    final timeLeftEstimator = ref.watch(timeLeftEstimatorProvider).value;
    ref.listen(openedBookImportsProvider, (_, openedBookImport) {
      _showOpenedBook(openedBookImport);
    });
    ref.listen(booksClosedAtEndProvider, (_, closedBook) {
      if (closedBook case AsyncData(value: final book)) {
        if (book.isFinished) {
          unawaited(_showFinishedBook(book));
        } else {
          _showReachedEndUnread(book);
        }
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text(LibraryScreen.title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _importFromDevice,
        icon: const Icon(Icons.add),
        label: const Text(LibraryScreen.addBookLabel),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: switch (library) {
          AsyncData(value: final books) when books.isEmpty => const EmptyState(
            icon: Icons.auto_stories_outlined,
            message: LibraryScreen.emptyMessage,
            hint: LibraryScreen.emptyHint,
          ),
          AsyncData(value: final books) => _shelves(books, timeLeftEstimator),
          AsyncError() => const EmptyState(
            icon: Icons.error_outline,
            message: LibraryScreen.loadFailedMessage,
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _shelves(List<Book> books, TimeLeftEstimator? timeLeftEstimator) {
    final currentBook = CurrentBook.among(books);
    final separateCurrentBook = _shelf.showsCurrentBookSeparately
        ? currentBook
        : null;
    final shelfBooks = [
      for (final book in books)
        if (_shelf.holds(book) && book.id != separateCurrentBook?.id) book,
    ];
    return CentredContent(
      maximumWidth: LibraryScreen.maximumContentWidth,
      padding: LibraryScreen._contentPadding,
      builder: (context, contentPadding) => CustomScrollView(
        slivers: [
          if (separateCurrentBook != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: contentPadding,
                child: CurrentlyReadingCard(
                  book: separateCurrentBook,
                  timeLeft: timeLeftEstimator?.timeLeftAt(
                    separateCurrentBook.readingProgress,
                  ),
                  onContinue: () => _open(separateCurrentBook),
                  onShowActions: () => _showActions(separateCurrentBook),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: contentPadding,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: LibraryScreen._shelfSpacing,
                  children: [
                    for (final shelf in LibraryShelf.values)
                      ChoiceChip(
                        label: Text(shelf.label),
                        selected: shelf == _shelf,
                        onSelected: (_) => setState(() => _shelf = shelf),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (shelfBooks.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.auto_stories_outlined,
                message: _shelf.emptyMessage,
              ),
            )
          else
            SliverPadding(
              padding: contentPadding + LibraryScreen._gridVerticalPadding,
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: LibraryScreen._maximumCardWidth,
                  childAspectRatio: LibraryScreen._cardAspectRatio,
                  crossAxisSpacing: LibraryScreen._gridSpacing,
                  mainAxisSpacing: LibraryScreen._gridSpacing,
                ),
                itemCount: shelfBooks.length,
                itemBuilder: (context, bookIndex) =>
                    _bookCard(shelfBooks[bookIndex]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _bookCard(Book book) => BookCard(
    book: book,
    onOpen: () => _open(book),
    onShowActions: () => _showActions(book),
  );

  Future<void> _showActions(Book book) => BookActionsSheet.show(
    context,
    book: book,
    onToggleFavourite: () => _controller.toggleFavourite(book),
    onToggleFinished: () => _toggleFinished(book),
    onSetAside: book.isInProgress && !book.isSetAside
        ? () => _controller.setAside(book)
        : null,
    onRemove: () => _controller.remove(book),
  );

  Future<void> _toggleFinished(Book book) async {
    if (book.isFinished) {
      await _controller.markUnfinished(book);
      return;
    }
    final Book finishedBook = await _controller.markFinished(book);
    if (mounted) {
      await _showFinishedBook(finishedBook);
    }
  }

  void _showReachedEndUnread(Book book) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(LibraryScreen.reachedEndUnreadMessage(book)),
          action: SnackBarAction(
            label: LibraryScreen.markFinishedActionLabel,
            onPressed: () => unawaited(_toggleFinished(book)),
          ),
        ),
      );

  Future<void> _open(Book book) async {
    final bookToFinishFirst = await _controller.bookToFinishFirst(book);
    if (!mounted) {
      return;
    }
    Book bookToOpen = book;
    if (bookToFinishFirst != null) {
      final shouldSwitch = await _askToFinishFirst(bookToFinishFirst);
      if (shouldSwitch == null || !mounted) {
        return;
      }
      if (shouldSwitch) {
        await _controller.setAside(bookToFinishFirst);
      } else {
        bookToOpen = bookToFinishFirst;
      }
    }
    await _controller.takeUpIfSetAside(bookToOpen);
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ReaderScreen(book: bookToOpen)),
    );
  }

  Future<bool?> _askToFinishFirst(Book currentBook) => showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text(LibraryScreen.finishFirstTitle),
      content: Text(LibraryScreen.finishFirstMessage(currentBook)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text(LibraryScreen.switchBooksLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text(LibraryScreen.keepReadingLabel),
        ),
      ],
    ),
  );

  Future<void> _importFromDevice() async {
    try {
      final importResult = await _controller.importFromDevice();
      if (importResult == null || !mounted) {
        return;
      }
      await _openImportedBook(importResult);
    } on Exception catch (importFailure) {
      if (mounted) {
        _showImportFailure(importFailure);
      }
    }
  }

  Future<void> _showOpenedBook(
    AsyncValue<BookImportResult> openedBookImport,
  ) async {
    switch (openedBookImport) {
      case AsyncData(value: final importResult):
        Navigator.of(context).popUntil((route) => route.isFirst);
        await _openImportedBook(importResult);
      case AsyncError(error: final Exception importFailure):
        _showImportFailure(importFailure);
      default:
    }
  }

  Future<void> _openImportedBook(BookImportResult importResult) {
    if (importResult.wasAlreadyInLibrary) {
      _showMessage(LibraryScreen.alreadyInLibraryMessage(importResult.book));
    }
    return _open(importResult.book);
  }

  void _showImportFailure(Exception failure) => _showMessage(
    failure is BookImportException
        ? failure.message
        : LibraryScreen.importFailedMessage,
  );

  Future<void> _showFinishedBook(Book book) async {
    final summary = await _controller.summaryOfFinished(book);
    if (mounted) {
      await FinishedBookDialog.show(context, summary);
    }
  }

  void _showMessage(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
}
