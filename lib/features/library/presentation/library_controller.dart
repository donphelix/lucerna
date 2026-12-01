import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lucerna/core/books/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/library/domain/book_import_result.dart';
import 'package:lucerna/features/library/domain/picked_file.dart';
import 'package:lucerna/features/library/library_providers.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/formats/format_providers.dart';

final libraryControllerProvider =
    AsyncNotifierProvider<LibraryController, List<Book>>(LibraryController.new);

class LibraryController extends AsyncNotifier<List<Book>> {
  static Book? currentBookIn(List<Book> booksMostRecentFirst) =>
      booksMostRecentFirst
          .where((book) => book.isInProgress && !book.isSetAside)
          .firstOrNull;

  @override
  Future<List<Book>> build() {
    final closedBookSubscription = ref
        .watch(progressSaverProvider)
        .bookIdsSavedOnClose
        .listen((_) => ref.invalidateSelf());
    ref.onDispose(closedBookSubscription.cancel);
    return ref.watch(bookRepositoryProvider).getAll();
  }

  Future<BookImportResult?> importFromDevice() async {
    final pickedFile = await ref
        .read(bookFilePickerProvider)
        .pickBook(ref.read(formatRegistryProvider).fileExtensions);
    if (pickedFile == null) {
      return null;
    }
    return importFile(pickedFile);
  }

  Future<BookImportResult> importFile(PickedFile bookFile) async {
    final importResult = await ref
        .read(bookImporterProvider)
        .importBook(bookFile.bytes, fileName: bookFile.name);
    ref.invalidateSelf();
    return importResult;
  }

  Future<Book?> bookToFinishFirst(Book bookToOpen) async {
    if (bookToOpen.isFinished) return null;
    final currentBook = currentBookIn(await future);
    if (currentBook == null || currentBook.id == bookToOpen.id) return null;
    return currentBook;
  }

  Future<void> setAside(Book book) async {
    await ref
        .read(bookRepositoryProvider)
        .setAside(book.id, ref.read(clockProvider)());
    ref.invalidateSelf();
  }

  Future<void> takeUpIfSetAside(Book book) async {
    if (!book.isSetAside) return;
    await ref.read(bookRepositoryProvider).takeUpAgain(book.id);
    ref.invalidateSelf();
  }

  Future<void> toggleFavourite(Book book) async {
    await ref
        .read(bookRepositoryProvider)
        .setFavourite(book.id, isFavourite: !book.isFavourite);
    ref.invalidateSelf();
  }

  Future<Book> recordReadThrough(Book book) async {
    if (book.isFinished || !book.hasBeenReadThrough) return book;
    final finishedAt = ref.read(clockProvider)();
    await ref.read(bookRepositoryProvider).markFinished(book.id, finishedAt);
    ref.invalidateSelf();
    return book.copyWith(finishedAt: finishedAt, clearSetAside: true);
  }

  Future<void> remove(Book book) async {
    await ref.read(bookRepositoryProvider).delete(book.id);
    await ref.read(bookStorageProvider).deleteBookDirectory(book.id);
    await ref.read(settingsRepositoryProvider).clearBookReaderSettings(book.id);
    ref.invalidateSelf();
  }
}
