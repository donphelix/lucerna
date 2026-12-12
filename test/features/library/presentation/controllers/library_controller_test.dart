import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/device/file_book_content_store.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/features/library/domain/logic/current_book.dart';
import 'package:lucerna/features/library/domain/models/picked_file.dart';
import 'package:lucerna/features/library/library_providers.dart';
import 'package:lucerna/features/library/presentation/controllers/library_controller.dart';
import 'package:lucerna/features/reader/domain/models/reader_event.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/formats/models/locator.dart';

import '../../../../support/epub_builder.dart';
import '../../../../support/fake_book_content_server.dart';
import '../../../../support/fake_book_file_picker.dart';
import '../../../../support/in_memory_book_repository.dart';
import '../../../../support/in_memory_progress_repository.dart';
import '../../../../support/in_memory_settings_repository.dart';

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
        bookContentStoreProvider.overrideWithValue(
          FileBookContentStore(booksDirectory),
        ),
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
    expect(filePicker.lastAllowedExtensions, ['epub', 'docx', 'pdf']);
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

  group('one book at a time', () {
    Book bookNamed(
      String title, {
      double readingProgress = 0,
      double readFraction = 0,
      DateTime? finishedAt,
      DateTime? setAsideAt,
    }) => Book(
      id: title.toLowerCase(),
      title: title,
      author: 'Author of $title',
      formatId: 'epub',
      addedAt: DateTime(2026),
      readingProgress: readingProgress,
      readFraction: readFraction,
      finishedAt: finishedAt,
      setAsideAt: setAsideAt,
    );

    test('the current book is the latest one started, not set aside', () {
      final emma = bookNamed('Emma', readingProgress: 0.2);

      expect(
        CurrentBook.among([
          bookNamed('Dracula'),
          bookNamed('Walden', readingProgress: 0.5, setAsideAt: DateTime(2026)),
          bookNamed('Ulysses', readingProgress: 1, finishedAt: DateTime(2026)),
          emma,
          bookNamed('Persuasion', readingProgress: 0.1),
        ]),
        emma,
      );
      expect(CurrentBook.among([bookNamed('Dracula')]), isNull);
    });

    test('a book opened but still on its first page is current', () {
      final justOpened = Book(
        id: 'dracula',
        title: 'Dracula',
        author: 'Bram Stoker',
        formatId: 'epub',
        addedAt: DateTime(2026),
        lastReadAt: DateTime(2026, 12),
      );

      expect(CurrentBook.among([justOpened]), justOpened);
    });

    test('marks a book read through as finished, and only then', () async {
      final readThrough = bookNamed(
        'Walden',
        readingProgress: 1,
        readFraction: 0.95,
      );
      final skimmed = bookNamed('Emma', readingProgress: 1, readFraction: 0.4);
      await books.add(readThrough);
      await books.add(skimmed);

      final finished = await controller().recordReadThrough(readThrough);
      final notFinished = await controller().recordReadThrough(skimmed);

      expect(finished.isFinished, isTrue);
      expect((await books.findById('walden'))!.isFinished, isTrue);
      expect(notFinished.isFinished, isFalse);
      expect((await books.findById('emma'))!.isFinished, isFalse);
    });

    test('marks any book finished by hand, and not finished again', () async {
      final skimmed = bookNamed('Emma', readingProgress: 0.5);
      await books.add(skimmed);

      final finished = await controller().markFinished(skimmed);

      expect(finished.isFinished, isTrue);
      expect((await books.findById('emma'))!.isFinished, isTrue);

      await controller().markUnfinished(finished);

      expect((await books.findById('emma'))!.isFinished, isFalse);
    });

    test('asks to finish the current book before another', () async {
      final walden = bookNamed('Walden', readingProgress: 0.4);
      await books.add(walden);

      expect(
        (await controller().bookToFinishFirst(bookNamed('Emma')))?.id,
        'walden',
      );
      expect(await controller().bookToFinishFirst(walden), isNull);
      expect(
        await controller().bookToFinishFirst(
          bookNamed('Ulysses', finishedAt: DateTime(2026)),
        ),
        isNull,
      );
    });
  });
}
