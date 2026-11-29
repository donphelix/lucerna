import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/adapters/format_registry.dart';
import 'package:lucerna/controllers/reader_controller.dart';
import 'package:lucerna/models/book.dart';
import 'package:lucerna/models/locator.dart';
import 'package:lucerna/models/reader_event.dart';
import 'package:lucerna/models/table_of_contents_entry.dart';
import 'package:lucerna/providers.dart';

import '../support/fake_format_support.dart';
import '../support/fake_reader_adapter.dart';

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

  ProviderContainer containerFor(FakeReaderAdapter readerAdapter) {
    final providerContainer = ProviderContainer(
      overrides: [
        formatRegistryProvider.overrideWithValue(
          FormatRegistry([FakeFormatSupport(readerAdapter)]),
        ),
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
}

class FileSystemFailure implements Exception {
  const FileSystemFailure();
}
