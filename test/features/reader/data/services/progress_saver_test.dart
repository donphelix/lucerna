import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/reader/data/services/progress_saver.dart';
import 'package:lucerna/features/reader/domain/models/reader_event.dart';
import 'package:lucerna/formats/models/locator.dart';

import '../../../../support/in_memory_progress_repository.dart';

void main() {
  const saveDelay = Duration(milliseconds: 20);
  late StreamController<ReaderEvent> readerEvents;
  late InMemoryProgressRepository progress;
  late ProgressSaver progressSaver;

  Locator locatorAt(double chapterProgression) => Locator(
    bookId: 'walden',
    chapterIndex: 0,
    chapterProgression: chapterProgression,
    bookProgression: chapterProgression / 2,
  );

  setUp(() {
    readerEvents = StreamController<ReaderEvent>.broadcast();
    progress = InMemoryProgressRepository();
    progressSaver = ProgressSaver(
      readerEvents.stream,
      progress,
      saveDelay: saveDelay,
    );
  });

  tearDown(() async {
    await progressSaver.dispose();
    await readerEvents.close();
  });

  test('saves only the latest position once page turns pause', () async {
    readerEvents
      ..add(PositionChanged(locatorAt(0.1)))
      ..add(PositionChanged(locatorAt(0.2)))
      ..add(PositionChanged(locatorAt(0.3)));
    await pumpEventQueue();
    expect(progress.savedLocators, isEmpty);

    await Future<void>.delayed(saveDelay * 2);

    expect(
      progress.savedLocators.map((locator) => locator.chapterProgression),
      [0.3],
    );
  });

  test('saves at once when the book closes and then announces it', () async {
    final announcedBookIds = progressSaver.bookIdsSavedOnClose.toList();

    readerEvents
      ..add(PositionChanged(locatorAt(0.6)))
      ..add(const BookClosed('walden'));
    await pumpEventQueue();
    await progressSaver.dispose();

    expect(progress.savedLocators.single.chapterProgression, 0.6);
    expect(await announcedBookIds, ['walden']);
  });

  test('saves at once when the app is hidden', () async {
    final appHidden = StreamController<void>();
    final saverWithLongDelay = ProgressSaver(
      readerEvents.stream,
      progress,
      saveNowRequests: appHidden.stream,
      saveDelay: const Duration(hours: 1),
    );
    addTearDown(saverWithLongDelay.dispose);
    addTearDown(appHidden.close);

    readerEvents.add(PositionChanged(locatorAt(0.7)));
    await pumpEventQueue();
    expect(progress.savedLocators, isEmpty);

    appHidden.add(null);
    await pumpEventQueue();

    expect(progress.savedLocators.single.chapterProgression, 0.7);
  });

  test('saves a pending position when it is disposed', () async {
    readerEvents.add(PositionChanged(locatorAt(0.8)));
    await pumpEventQueue();

    await progressSaver.dispose();

    expect(progress.savedLocators.single.chapterProgression, 0.8);
  });

  test('keeps saving after a failed save', () async {
    final failingOnce = _FailingOnceProgressRepository();
    await progressSaver.dispose();
    progressSaver = ProgressSaver(
      readerEvents.stream,
      failingOnce,
      saveDelay: saveDelay,
    );

    readerEvents.add(PositionChanged(locatorAt(0.1)));
    await Future<void>.delayed(saveDelay * 2);
    readerEvents.add(PositionChanged(locatorAt(0.2)));
    await Future<void>.delayed(saveDelay * 2);

    expect(failingOnce.savedLocators.single.chapterProgression, 0.2);
  });
}

class _FailingOnceProgressRepository extends InMemoryProgressRepository {
  bool _hasFailed = false;

  @override
  Future<void> save(Locator locator) async {
    if (!_hasFailed) {
      _hasFailed = true;
      throw Exception('The disk is full.');
    }
    await super.save(locator);
  }
}
