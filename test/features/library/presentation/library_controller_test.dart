import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/file_book_storage.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/features/library/domain/picked_file.dart';
import 'package:lucerna/features/library/library_providers.dart';
import 'package:lucerna/features/library/presentation/library_controller.dart';
import 'package:lucerna/features/reader/domain/reader_event.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/formats/locator.dart';

import '../../../support/in_memory_progress_repository.dart';
import '../../../support/epub_builder.dart';
import '../../../support/fake_book_content_server.dart';
import '../../../support/fake_book_file_picker.dart';
import '../../../support/in_memory_book_repository.dart';
import '../../../support/in_memory_settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory booksDirectory;
  late InMemoryBookRepository books;
  late FakeBookFilePicker filePicker;
  late InMemoryProgressRepository progress;
  late InMemorySettingsRepository settings;
  late ProviderContainer container;

  setUp(() async {
    booksDirectory = await Directory.systemTemp.createTemp('lucerna_library_');
    books = InMemoryBookRepository();
    progress = InMemoryProgressRepository();
    settings = InMemorySettingsRepository();
    filePicker = FakeBookFilePicker(
      PickedFile(name: 'walden.epub', bytes: const EpubBuilder().build()),
    );
    container = ProviderContainer(
      overrides: [
        bookStorageProvider.overrideWithValue(FileBookStorage(booksDirectory)),
        bookRepositoryProvider.overrideWithValue(books),
        bookFilePickerProvider.overrideWithValue(filePicker),
        bookServerProvider.overrideWithValue(FakeBookContentServer()),
        progressRepositoryProvider.overrideWithValue(progress),
        settingsRepositoryProvider.overrideWithValue(settings),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await booksDirectory.delete(recursive: true);
  });

  LibraryController controller() =>
      container.read(libraryControllerProvider.notifier);

  Future<List<String>> libraryTitles() async =>
      (await container.read(libraryControllerProvider.future))
          .map((book) => book.title)
          .toList();

  test('starts with the books in the repository', () async {
    expect(await libraryTitles(), isEmpty);
  });

  test('imports a picked book and shows it in the library', () async {
    final importResult = await controller().importFromDevice();

    expect(importResult?.book.title, 'Walden');
    expect(filePicker.lastAllowedExtensions, ['epub']);
    expect(await libraryTitles(), ['Walden']);
  });

  test('imports a book opened from another app', () async {
    final importResult = await controller().importFile(
      PickedFile(name: 'walden.epub', bytes: const EpubBuilder().build()),
    );

    expect(importResult.wasAlreadyInLibrary, isFalse);
    expect(await libraryTitles(), ['Walden']);
  });

  test('does nothing when the picker is cancelled', () async {
    filePicker.fileToPick = null;

    expect(await controller().importFromDevice(), isNull);
    expect(await libraryTitles(), isEmpty);
  });

  test('removes a book and its files', () async {
    final importResult = await controller().importFromDevice();

    final bookId = importResult!.book.id;
    settings.storedBookReaderSettings[bookId] = const ReaderSettings(
      fontScale: 1.4,
    );

    await controller().remove(importResult.book);

    expect(await libraryTitles(), isEmpty);
    expect(booksDirectory.listSync(), isEmpty);
    expect(settings.storedBookReaderSettings, isEmpty);
  });

  test(
    'reloads the library once the position of a closed book is saved',
    () async {
      final importResult = await controller().importFromDevice();
      final bookId = importResult!.book.id;
      await libraryTitles();

      container
          .read(readerEventsProvider)
          .emit(
            PositionChanged(
              Locator(
                bookId: bookId,
                chapterIndex: 2,
                chapterProgression: 0.5,
                bookProgression: 0.45,
              ),
            ),
          );
      container.read(readerEventsProvider).emit(BookClosed(bookId));
      await pumpEventQueue();

      expect(progress.savedLocators.single.bookProgression, 0.45);
      expect(container.read(libraryControllerProvider).isLoading, isTrue);
    },
  );
}
