import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/core/settings/reader_theme.dart';
import 'package:lucerna/features/reader/domain/reader_event.dart';
import 'package:lucerna/features/reader/presentation/reader_controller.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/formats/chapter_page.dart';
import 'package:lucerna/formats/format_providers.dart';
import 'package:lucerna/formats/format_registry.dart';
import 'package:lucerna/formats/locator.dart';
import 'package:lucerna/formats/table_of_contents_entry.dart';

import '../../../support/fake_format_support.dart';
import '../../../support/fake_reader_adapter.dart';
import '../../../support/in_memory_progress_repository.dart';
import '../../../support/in_memory_settings_repository.dart';

void main() {
  final book = Book(
    id: 'walden',
    title: 'Walden',
    author: 'Henry David Thoreau',
    formatId: FakeFormatSupport.id,
    addedAt: DateTime(2026),
  );
  const locator = Locator(
    bookId: 'walden',
    chapterIndex: 1,
    chapterProgression: 0.5,
    bookProgression: 0.3,
  );

  late FakeReaderAdapter adapter;
  late ProviderContainer container;
  late List<ReaderEvent> readerEvents;
  late InMemoryProgressRepository progress;
  late InMemorySettingsRepository settings;

  ProviderContainer containerFor(FakeReaderAdapter readerAdapter) {
    final providerContainer = ProviderContainer(
      overrides: [
        formatRegistryProvider.overrideWithValue(
          FormatRegistry([FakeFormatSupport(readerAdapter)]),
        ),
        progressRepositoryProvider.overrideWithValue(progress),
        settingsRepositoryProvider.overrideWithValue(settings),
      ],
    );
    providerContainer
        .read(readerEventsProvider)
        .stream
        .listen(readerEvents.add);
    return providerContainer;
  }

  setUp(() {
    readerEvents = [];
    progress = InMemoryProgressRepository();
    settings = InMemorySettingsRepository();
    adapter = FakeReaderAdapter(
      tableOfContents: const [
        TableOfContentsEntry(title: 'Economy', chapterIndex: 1),
      ],
    );
    container = containerFor(adapter);
  });

  tearDown(() => container.dispose());

  Future<ProviderSubscription<Object?>> openReader() async {
    final subscription = container.listen(
      readerControllerProvider(book),
      (_, _) {},
    );
    await pumpEventQueue();
    return subscription;
  }

  ReaderController controller() =>
      container.read(readerControllerProvider(book).notifier);

  test('opens the book and announces it', () async {
    await openReader();

    final readerState = container.read(readerControllerProvider(book));
    expect(readerState.adapter, same(adapter));
    expect(readerState.tableOfContents.single.title, 'Economy');
    expect(adapter.openedBook, same(book));
    expect(readerEvents, [isA<BookOpened>()]);
  });

  test('turns pages and jumps to chapters through the adapter', () async {
    await openReader();

    controller().nextPage();
    controller().previousPage();
    controller().toggleMenu();
    controller().goToChapter(1);

    expect(adapter.calls, ['open', 'next', 'previous', 'chapter 1']);
    expect(
      container.read(readerControllerProvider(book)).isMenuVisible,
      isFalse,
    );
  });

  test('moves to the next and previous chapter from the current one', () async {
    await openReader();
    adapter.positionController.add(locator);
    await pumpEventQueue();

    controller().nextChapter();
    controller().previousChapter();

    expect(adapter.calls, ['open', 'chapter 2', 'chapter 0']);
  });

  test('names the chapter being read from the table of contents', () async {
    await openReader();
    final readerStateBefore = container.read(readerControllerProvider(book));

    adapter.positionController.add(locator);
    await pumpEventQueue();

    expect(readerStateBefore.currentChapterTitle, isNull);
    expect(
      container.read(readerControllerProvider(book)).currentChapterTitle,
      'Economy',
    );
  });

  test('toggles the menu', () async {
    await openReader();

    controller().toggleMenu();

    expect(
      container.read(readerControllerProvider(book)).isMenuVisible,
      isTrue,
    );
  });

  test('tracks progress and passes positions on', () async {
    await openReader();

    adapter.positionController.add(locator);
    await pumpEventQueue();

    expect(container.read(readerControllerProvider(book)).bookProgression, 0.3);
    expect(
      readerEvents.last,
      isA<PositionChanged>().having(
        (event) => event.locator,
        'locator',
        locator,
      ),
    );
  });

  test('tracks the page number within the chapter', () async {
    await openReader();

    adapter.chapterPageController.add(const ChapterPage(number: 2, count: 9));
    await pumpEventQueue();

    expect(
      container.read(readerControllerProvider(book)).chapterPage,
      const ChapterPage(number: 2, count: 9),
    );
  });

  test(
    'closes the adapter and announces it when the reader goes away',
    () async {
      final subscription = await openReader();

      subscription.close();
      await pumpEventQueue();

      expect(adapter.isClosed, isTrue);
      expect(readerEvents.last, isA<BookClosed>());
    },
  );

  test('shows a failure when the book cannot be opened', () async {
    container.dispose();
    final failingAdapter = FakeReaderAdapter(
      openFailure: const FileSystemFailure(),
    );
    container = containerFor(failingAdapter);

    await openReader();

    final readerState = container.read(readerControllerProvider(book));
    expect(readerState.openFailure, isA<FileSystemFailure>());
    expect(readerState.isOpening, isFalse);
    expect(failingAdapter.isClosed, isTrue);
    expect(readerEvents, isEmpty);
  });

  test('opens at the saved position with the saved display settings', () async {
    progress.locatorsByBookId[book.id] = locator;
    settings.storedReaderSettings = const ReaderSettings(
      theme: ReaderTheme.sepia,
      fontScale: 1.4,
    );

    await openReader();

    final readerState = container.read(readerControllerProvider(book));
    expect(adapter.openedAt, same(locator));
    expect(adapter.appliedSettings.single.theme, ReaderTheme.sepia);
    expect(readerState.settings.fontScale, 1.4);
    expect(readerState.bookProgression, 0.3);
    expect(readerState.canRestyle, isTrue);
  });

  test('applies and remembers new display settings', () async {
    await openReader();
    const darkSettings = ReaderSettings(
      theme: ReaderTheme.dark,
      fontScale: 1.2,
    );

    await controller().updateSettings(darkSettings);

    expect(adapter.appliedSettings.last, same(darkSettings));
    expect(settings.storedReaderSettings, same(darkSettings));
    expect(
      container.read(readerControllerProvider(book)).settings,
      same(darkSettings),
    );
  });
}

class FileSystemFailure implements Exception {
  const FileSystemFailure();
}
