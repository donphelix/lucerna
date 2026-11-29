import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/reader/domain/reader_event.dart';
import 'package:lucerna/features/routine/data/session_tracker.dart';
import 'package:lucerna/formats/locator.dart';

import '../../../support/in_memory_session_repository.dart';

void main() {
  final readingStartsAt = DateTime(2026, 11, 29, 20);
  const pageTurn = PositionChangedFactory();
  late DateTime now;
  late StreamController<ReaderEvent> readerEvents;
  late InMemorySessionRepository sessions;
  late SessionTracker sessionTracker;

  setUp(() {
    now = readingStartsAt;
    readerEvents = StreamController<ReaderEvent>.broadcast(sync: true);
    sessions = InMemorySessionRepository();
    sessionTracker = SessionTracker(
      readerEvents.stream,
      sessions,
      clock: () => now,
    );
  });

  tearDown(() async {
    await sessionTracker.dispose();
    await readerEvents.close();
  });

  void passTime(Duration duration) => now = now.add(duration);

  List<Duration> recordedDurations() => [
    for (final session in sessions.addedSessions) session.duration,
  ];

  Future<void> settle() => pumpEventQueue();

  test('records the time between opening and closing a book', () async {
    readerEvents.add(const BookOpened('walden'));
    passTime(const Duration(minutes: 2));
    readerEvents.add(pageTurn.create());
    passTime(const Duration(minutes: 1));
    readerEvents.add(const BookClosed('walden'));
    await settle();

    expect(recordedDurations(), [const Duration(minutes: 3)]);
    expect(sessions.addedSessions.single.bookId, 'walden');
    expect(sessions.addedSessions.single.startedAt, readingStartsAt);
  });

  test('ignores sessions that are too short to count', () async {
    readerEvents.add(const BookOpened('walden'));
    passTime(const Duration(seconds: 5));
    readerEvents.add(const BookClosed('walden'));
    await settle();

    expect(sessions.addedSessions, isEmpty);
  });

  test('splits the session after a long pause and counts no more than the idle limit', () async {
    readerEvents.add(const BookOpened('walden'));
    passTime(const Duration(minutes: 2));
    readerEvents.add(pageTurn.create());
    passTime(const Duration(minutes: 40));
    readerEvents.add(pageTurn.create());
    passTime(const Duration(minutes: 3));
    readerEvents.add(const BookClosed('walden'));
    await settle();

    expect(recordedDurations(), [
      const Duration(minutes: 2) + SessionTracker.defaultIdleLimit,
      const Duration(minutes: 3),
    ]);
  });

  test(
    'caps a session left open without page turns at the idle limit',
    () async {
      readerEvents.add(const BookOpened('walden'));
      passTime(const Duration(hours: 2));
      readerEvents.add(const BookClosed('walden'));
      await settle();

      expect(recordedDurations(), [SessionTracker.defaultIdleLimit]);
    },
  );

  test('stops counting while the app is in the background', () async {
    readerEvents.add(const BookOpened('walden'));
    passTime(const Duration(minutes: 4));
    sessionTracker.pause();
    passTime(const Duration(hours: 1));
    sessionTracker.resume();
    passTime(const Duration(minutes: 2));
    readerEvents.add(const BookClosed('walden'));
    await settle();

    expect(recordedDurations(), [
      const Duration(minutes: 4),
      const Duration(minutes: 2),
    ]);
  });

  test('does not start a session on resume when no book is open', () async {
    sessionTracker.resume();
    passTime(const Duration(minutes: 3));
    sessionTracker.pause();
    await settle();

    expect(sessions.addedSessions, isEmpty);
  });

  test('announces each session after it is saved', () async {
    final announcedSessions = sessionTracker.recordedSessions.toList();

    readerEvents.add(const BookOpened('walden'));
    passTime(const Duration(minutes: 1));
    readerEvents.add(const BookClosed('walden'));
    await sessionTracker.dispose();

    expect(
      (await announcedSessions).single.duration,
      const Duration(minutes: 1),
    );
  });
}

class PositionChangedFactory {
  const PositionChangedFactory();

  PositionChanged create() => PositionChanged(
    const Locator(
      bookId: 'walden',
      chapterIndex: 0,
      chapterProgression: 0.5,
      bookProgression: 0.1,
    ),
  );
}
