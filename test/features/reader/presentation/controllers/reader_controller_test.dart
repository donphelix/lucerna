import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/reader_theme_choice.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';
import 'package:lucerna/features/reader/domain/models/reader_event.dart';
import 'package:lucerna/features/reader/presentation/controllers/reader_controller.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/formats/format_providers.dart';
import 'package:lucerna/formats/format_registry.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';
import 'package:lucerna/formats/models/chapter_page.dart';
import 'package:lucerna/formats/models/locator.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';
import 'package:lucerna/formats/models/wheel_scroll.dart';

import '../../../../support/fake_format_support.dart';
import '../../../../support/fake_reader_adapter.dart';
import '../../../../support/in_memory_progress_repository.dart';
import '../../../../support/in_memory_settings_repository.dart';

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
  late StreamController<void> appShown;
  DateTime now = DateTime(2026, 11, 30, 10);

  ProviderContainer containerFor(ReaderAdapter readerAdapter) {
    final providerContainer = ProviderContainer(
      overrides: [
        formatRegistryProvider.overrideWithValue(
          FormatRegistry([FakeFormatSupport(readerAdapter)]),
        ),
        progressRepositoryProvider.overrideWithValue(progress),
        settingsRepositoryProvider.overrideWithValue(settings),
        clockProvider.overrideWithValue(() => now),
        appShownProvider.overrideWithValue(appShown.stream),
      ],
    );
    providerContainer
        .read(readerEventsProvider)
        .stream
        .listen(readerEvents.add);
    return providerContainer;
  }

  setUp(() {
    now = DateTime(2026, 11, 30, 10);
    appShown = StreamController<void>.broadcast();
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

  tearDown(() async {
    container.dispose();
    await appShown.close();
  });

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

  test('clicking the page turns it at the sides', () async {
    await openReader();

    adapter.clickController.add(0.9);
    adapter.clickController.add(0.1);
    await pumpEventQueue();

    expect(adapter.calls, ['open', 'next', 'previous']);
  });

  test('scrolling the mouse wheel turns pages in page mode', () async {
    await openReader();

    adapter.wheelScrollController.add(const WheelScroll(40));
    await pumpEventQueue();
    now = now.add(const Duration(seconds: 1));
    adapter.wheelScrollController.add(const WheelScroll(-40));
    await pumpEventQueue();

    expect(adapter.calls, ['open', 'next', 'previous']);
  });

  test('scrolling the mouse wheel turns pages of a zoomable book', () async {
    final zoomableAdapter = FakeZoomableReaderAdapter();
    container = containerFor(zoomableAdapter);
    await openReader();

    zoomableAdapter.wheelScrollController.add(const WheelScroll(40));
    await pumpEventQueue();

    expect(zoomableAdapter.calls, ['open', 'next']);
  });

  test('scrolling the mouse wheel leaves a scrolled page alone', () async {
    settings.storedReaderSettings = const ReaderSettings(
      layout: ReaderLayout.scrolled,
    );
    await openReader();

    adapter.wheelScrollController.add(const WheelScroll(40, movesPage: true));
    await pumpEventQueue();

    expect(adapter.calls, ['open']);
  });

  test('scrolling on at the end of a scrolled chapter turns it', () async {
    settings.storedReaderSettings = const ReaderSettings(
      layout: ReaderLayout.scrolled,
    );
    await openReader();

    adapter.wheelScrollController.add(const WheelScroll(40));
    await pumpEventQueue();

    expect(adapter.calls, ['open', 'next']);
  });

  test('the scroll that reaches the end of a chapter stops there', () async {
    settings.storedReaderSettings = const ReaderSettings(
      layout: ReaderLayout.scrolled,
    );
    await openReader();

    adapter.wheelScrollController.add(const WheelScroll(40, movesPage: true));
    adapter.wheelScrollController.add(const WheelScroll(30));
    await pumpEventQueue();
    expect(adapter.calls, ['open']);

    now = now.add(const Duration(seconds: 1));
    adapter.wheelScrollController.add(const WheelScroll(40));
    await pumpEventQueue();
    expect(adapter.calls, ['open', 'next']);
  });

  test('clicking the middle of the page toggles the menu', () async {
    await openReader();

    adapter.clickController.add(0.5);
    await pumpEventQueue();

    expect(
      container.read(readerControllerProvider(book)).isMenuVisible,
      isTrue,
    );
    expect(adapter.calls, ['open']);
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

  bool isMenuVisible() =>
      container.read(readerControllerProvider(book)).isMenuVisible;

  Future<void> showPage(int number, {int count = 5}) async {
    adapter.chapterPageController.add(
      ChapterPage(number: number, count: count),
    );
    await pumpEventQueue();
  }

  test('shows the menu at the end of a chapter', () async {
    await openReader();

    await showPage(4);
    expect(isMenuVisible(), isFalse);

    await showPage(5);
    expect(isMenuVisible(), isTrue);
  });

  test(
    'hides the menu shown for a chapter end once the reader moves on',
    () async {
      await openReader();
      await showPage(5);

      await showPage(1, count: 9);

      expect(isMenuVisible(), isFalse);
    },
  );

  test(
    'keeps a menu the reader opened while moving away from the end',
    () async {
      await openReader();
      await showPage(5);
      controller()
        ..toggleMenu()
        ..toggleMenu();

      await showPage(4);

      expect(isMenuVisible(), isTrue);
    },
  );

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

  group('marks positions reached by jumping', () {
    Future<bool> nextPositionIsJump() async {
      adapter.positionController.add(locator);
      await pumpEventQueue();
      return (readerEvents.last as PositionChanged).isJump;
    }

    test('a position reported while the book opens is a jump', () async {
      await openReader();

      expect(await nextPositionIsJump(), isTrue);
    });

    test('a page turn is not a jump', () async {
      await openReader();
      controller().nextPage();

      expect(await nextPositionIsJump(), isFalse);
    });

    test('opening a chapter from the contents is a jump', () async {
      await openReader();
      controller().nextPage();
      controller().goToChapter(1);

      expect(await nextPositionIsJump(), isTrue);
    });

    test('skipping to the next chapter mid-chapter is a jump', () async {
      await openReader();
      await showPage(2);
      controller().nextChapter();

      expect(await nextPositionIsJump(), isTrue);
    });

    test('the next chapter button at the end of a chapter is not', () async {
      await openReader();
      await showPage(5);
      controller().nextChapter();

      expect(await nextPositionIsJump(), isFalse);
    });

    test('scrolling by touch is not a jump', () async {
      settings.storedReaderSettings = const ReaderSettings(
        layout: ReaderLayout.scrolled,
      );
      await openReader();
      controller().notePageTouched();
      now = now.add(const Duration(seconds: 1));

      expect(await nextPositionIsJump(), isFalse);
      expect(await nextPositionIsJump(), isFalse);
    });

    test('scrolling with the mouse wheel is not a jump', () async {
      settings.storedReaderSettings = const ReaderSettings(
        layout: ReaderLayout.scrolled,
      );
      await openReader();
      adapter.wheelScrollController.add(const WheelScroll(40));
      await pumpEventQueue();
      now = now.add(const Duration(seconds: 1));

      expect(await nextPositionIsJump(), isFalse);
      expect(await nextPositionIsJump(), isFalse);
    });

    test('a scroll position long after the last touch is a jump', () async {
      settings.storedReaderSettings = const ReaderSettings(
        layout: ReaderLayout.scrolled,
      );
      await openReader();
      controller().notePageTouched();
      now = now.add(
        ReaderController.scrollingTouchWindow + const Duration(seconds: 1),
      );

      expect(await nextPositionIsJump(), isTrue);
    });

    test('swiping a zoomable page by touch is not a jump', () async {
      container.dispose();
      final zoomableAdapter = FakeZoomableReaderAdapter();
      container = containerFor(zoomableAdapter);
      await openReader();
      controller().notePageTouched();
      zoomableAdapter.positionController.add(locator);
      await pumpEventQueue();

      expect((readerEvents.last as PositionChanged).isJump, isFalse);
    });

    test('touching the page does not count in page mode', () async {
      await openReader();
      controller().notePageTouched();

      expect(await nextPositionIsJump(), isTrue);
    });

    test('new display settings are a jump', () async {
      await openReader();
      await controller().updateSettings(const ReaderSettings(fontScale: 1.4));

      expect(await nextPositionIsJump(), isTrue);
    });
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
      themeChoice: ReaderThemeChoice.evening,
      fontScale: 1.4,
    );

    await openReader();

    final readerState = container.read(readerControllerProvider(book));
    expect(adapter.openedAt, same(locator));
    expect(
      adapter.appliedSettings.single.themeChoice,
      ReaderThemeChoice.evening,
    );
    expect(adapter.appliedThemes.single, ReaderTheme.evening);
    expect(readerState.settings.fontScale, 1.4);
    expect(readerState.bookProgression, 0.3);
    expect(readerState.canRestyle, isTrue);
  });

  test('gives a book with a fixed layout only its theme', () async {
    container.dispose();
    final fixedLayoutAdapter = FakeFixedLayoutReaderAdapter();
    container = containerFor(fixedLayoutAdapter);

    await openReader();
    now = DateTime(2026, 11, 30, 22);
    appShown.add(null);
    await pumpEventQueue();
    await controller().updateSettings(
      const ReaderSettings(themeChoice: ReaderThemeChoice.midnight),
    );

    final readerState = container.read(readerControllerProvider(book));
    expect(fixedLayoutAdapter.appliedThemes, [
      ReaderTheme.day,
      ReaderTheme.night,
      ReaderTheme.midnight,
    ]);
    expect(readerState.canChangeTheme, isTrue);
    expect(readerState.canRestyle, isFalse);
  });

  test('gives a zoomable book its theme, page turning and zoom', () async {
    container.dispose();
    final zoomableAdapter = FakeZoomableReaderAdapter();
    container = containerFor(zoomableAdapter);

    await openReader();
    await controller().updateSettings(
      const ReaderSettings(layout: ReaderLayout.scrolled, zoom: 1.5),
    );

    final readerState = container.read(readerControllerProvider(book));
    expect(zoomableAdapter.appliedLayouts, [
      ReaderLayout.paged,
      ReaderLayout.scrolled,
    ]);
    expect(zoomableAdapter.appliedZooms, [1.0, 1.5]);
    expect(readerState.canZoom, isTrue);
    expect(readerState.canChangeLayout, isTrue);
    expect(readerState.canRestyle, isFalse);
    expect(settings.storedBookReaderSettings[book.id]?.zoom, 1.5);
  });

  test('follows the time of day with the automatic theme', () async {
    await openReader();
    expect(
      container.read(readerControllerProvider(book)).theme,
      ReaderTheme.day,
    );

    now = DateTime(2026, 11, 30, 22);
    appShown.add(null);
    await pumpEventQueue();

    expect(
      container.read(readerControllerProvider(book)).theme,
      ReaderTheme.night,
    );
    expect(adapter.appliedThemes.last, ReaderTheme.night);
  });

  test('follows the theme times set in Settings', () async {
    settings.storedThemeTimes = const ThemeTimes(dayStartsAt: 5 * 60);
    now = DateTime(2026, 11, 30, 5, 30);
    await openReader();

    final readerState = container.read(readerControllerProvider(book));
    expect(readerState.theme, ReaderTheme.day);
    expect(readerState.themeTimes, settings.storedThemeTimes);
  });

  test('keeps a chosen theme whatever the time of day', () async {
    settings.storedReaderSettings = const ReaderSettings(
      themeChoice: ReaderThemeChoice.midnight,
    );
    await openReader();

    now = DateTime(2026, 11, 30, 12);
    appShown.add(null);
    await pumpEventQueue();

    expect(
      container.read(readerControllerProvider(book)).theme,
      ReaderTheme.midnight,
    );
  });

  test('applies and remembers new display settings', () async {
    await openReader();
    const darkSettings = ReaderSettings(
      themeChoice: ReaderThemeChoice.night,
      fontScale: 1.2,
    );

    await controller().updateSettings(darkSettings);

    expect(adapter.appliedSettings.last, same(darkSettings));
    expect(settings.storedBookReaderSettings[book.id], same(darkSettings));
    expect(settings.storedReaderSettings, const ReaderSettings());
    expect(
      container.read(readerControllerProvider(book)).settings,
      same(darkSettings),
    );
  });

  test('opens a book with its own display settings', () async {
    settings.storedReaderSettings = const ReaderSettings(fontScale: 1.1);
    settings.storedBookReaderSettings[book.id] = const ReaderSettings(
      fontScale: 1.6,
    );

    await openReader();

    final readerState = container.read(readerControllerProvider(book));
    expect(readerState.settings.fontScale, 1.6);
    expect(readerState.defaultSettings.fontScale, 1.1);
  });

  test('opens a book without its own settings with the defaults', () async {
    settings.storedReaderSettings = const ReaderSettings(fontScale: 1.1);

    await openReader();

    expect(
      container.read(readerControllerProvider(book)).settings.fontScale,
      1.1,
    );
  });

  test('restoring the defaults lets the book follow them again', () async {
    settings.storedReaderSettings = const ReaderSettings(fontScale: 1.1);
    settings.storedBookReaderSettings[book.id] = const ReaderSettings(
      fontScale: 1.6,
    );
    await openReader();

    await controller().updateSettings(const ReaderSettings(fontScale: 1.1));

    expect(settings.storedBookReaderSettings, isEmpty);
  });
}

class FileSystemFailure implements Exception {
  const FileSystemFailure();
}
