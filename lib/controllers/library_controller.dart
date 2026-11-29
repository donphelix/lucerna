import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/book.dart';
import '../models/book_import_result.dart';
import '../providers.dart';

final libraryControllerProvider =
    AsyncNotifierProvider<LibraryController, List<Book>>(LibraryController.new);

class LibraryController extends AsyncNotifier<List<Book>> {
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

    final importResult = await ref
        .read(bookImporterProvider)
        .importBook(pickedFile.bytes, fileName: pickedFile.name);
    ref.invalidateSelf();

    return importResult;
  }

  Future<void> remove(Book book) async {
    await ref.read(bookRepositoryProvider).delete(book.id);
    await ref.read(bookStorageProvider).deleteBookDirectory(book.id);
    ref.invalidateSelf();
  }
}
