import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/formats/interfaces/base_reader_adapter.dart';
import 'package:lucerna/formats/models/locator.dart';
import 'package:material_ui/material_ui.dart';

class _RecordingAdapter extends BaseReaderAdapter {
  final steps = <String>[];

  void announce(Locator locator) => reportPosition(locator);

  @override
  Future<void> onOpen(Book book, Locator? startAt) async =>
      steps.add('open ${book.id} at ${startAt?.chapterIndex}');

  @override
  Future<void> onNextPage() async => steps.add('next');

  @override
  Future<void> onPreviousPage() async => steps.add('previous');

  @override
  Future<void> onClose() async => steps.add('close');

  @override
  Widget buildView() => const SizedBox();
}

void main() {
  final book = Book(
    id: 'walden',
    title: 'Walden',
    author: 'Henry David Thoreau',
    formatId: 'epub',
    addedAt: DateTime(2026),
  );
  const locator = Locator(
    bookId: 'walden',
    chapterIndex: 2,
    chapterProgression: 0.5,
    bookProgression: 0.25,
  );

  late _RecordingAdapter adapter;

  setUp(() => adapter = _RecordingAdapter());

  test('ignores page turns until a book is open', () async {
    await adapter.nextPage();
    await adapter.previousPage();

    expect(adapter.steps, isEmpty);
  });

  test('opens, turns pages and closes in order', () async {
    await adapter.open(book, startAt: locator);
    await adapter.nextPage();
    await adapter.previousPage();
    await adapter.close();
    await adapter.nextPage();

    expect(adapter.steps, ['open walden at 2', 'next', 'previous', 'close']);
  });

  test('refuses to open a second book', () async {
    await adapter.open(book);

    await expectLater(adapter.open(book), throwsStateError);
  });

  test('refuses to reopen after closing', () async {
    await adapter.open(book);
    await adapter.close();

    await expectLater(adapter.open(book), throwsStateError);
  });

  test(
    'passes reported positions on and finishes the stream on close',
    () async {
      await adapter.open(book);
      final positions = adapter.positionChanges.toList();

      adapter.announce(locator);
      await adapter.close();
      adapter.announce(locator);

      expect(await positions, [locator]);
    },
  );

  test('closing an adapter that never opened skips the close step', () async {
    await adapter.close();

    expect(adapter.steps, isEmpty);
  });
}
