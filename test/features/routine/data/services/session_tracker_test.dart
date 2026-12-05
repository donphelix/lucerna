import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/reader/domain/models/reader_event.dart';
import 'package:lucerna/features/routine/data/services/session_tracker.dart';
import 'package:lucerna/formats/models/chapter_words.dart';
import 'package:lucerna/formats/models/locator.dart';

import '../../../../support/in_memory_session_repository.dart';

void main() {
  final readingStartsAt = DateTime(2026, 11, 29, 20);
  const longestCountedPage = SessionTracker.defaultLongestCountedPage;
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

  void openBook() => readerEvents.add(const BookOpened('walden'));

  void closeBook() => readerEvents.add(const BookClosed('walden'));

  void showPosition(double bookProgression, {bool isJump = false}) =>
      readerEvents.add(
        PositionChanged(
          Locator(
            bookId: 'walden',
            chapterIndex: 0,
            chapterProgression: bookProgression,
            bookProgression: bookProgression,
          ),
          isJump: isJump,
        ),
      );

  void readPage(Duration timeOnPage, {required double nextPosition}) {
    passTime(timeOnPage);
    showPosition(nextPosition);
  }

  Future<List<Duration>> recordedDurations() async {
    await pumpEventQueue();
    return [for (final session in sessions.addedSessions) session.duration];
  }

  test('counts the time on each page left by moving forward', () async {
    openBook();
    showPosition(0.10);
    readPage(const Duration(minutes: 1), nextPosition: 0.11);
    readPage(const Duration(minutes: 2), nextPosition: 0.12);
    closeBook();

    expect(await recordedDurations(), [const Duration(minutes: 3)]);
    final session = sessions.addedSessions.single;
    expect(session.bookId, 'walden');
    expect(session.startedAt, readingStartsAt);
    expect(session.startProgress, 0.10);
    expect(session.endProgress, 0.12);
  });

  test('announces the session in progress after each counted page', () async {
    final sessionsInProgress = <Duration>[];
    final subscription = sessionTracker.sessionsInProgress.listen(
      (session) => sessionsInProgress.add(session.duration),
    );
    addTearDown(subscription.cancel);
    openBook();
    showPosition(0.10);
    readPage(const Duration(minutes: 1), nextPosition: 0.11);
    readPage(const Duration(minutes: 2), nextPosition: 0.12);
    readPage(const Duration(minutes: 1), nextPosition: 0.11);
    await pumpEventQueue();

    expect(sessionsInProgress, [
      const Duration(minutes: 1),
      const Duration(minutes: 3),
    ]);
  });

  test('counts nothing for a book left open without turning a page', () async {
    openBook();
    showPosition(0.10);
    passTime(const Duration(hours: 2));
    closeBook();

    expect(await recordedDurations(), isEmpty);
  });

  test('counts nothing for the page you are on when the book closes', () async {
    openBook();
    showPosition(0.10);
    readPage(const Duration(minutes: 1), nextPosition: 0.11);
    passTime(const Duration(minutes: 2));
    closeBook();

    expect(await recordedDurations(), [const Duration(minutes: 1)]);
  });

  test('counts at most the longest counted page for one page', () async {
    openBook();
    showPosition(0.10);
    readPage(const Duration(minutes: 1), nextPosition: 0.11);
    readPage(const Duration(minutes: 40), nextPosition: 0.12);
    readPage(const Duration(minutes: 2), nextPosition: 0.13);
    closeBook();

    expect(await recordedDurations(), [
      const Duration(minutes: 1) + longestCountedPage,
      const Duration(minutes: 2),
    ]);
  });

  test('counts nothing for a page left by going back', () async {
    openBook();
    showPosition(0.10);
    readPage(const Duration(minutes: 1), nextPosition: 0.11);
    readPage(const Duration(minutes: 2), nextPosition: 0.10);
    readPage(const Duration(minutes: 1), nextPosition: 0.11);
    closeBook();

    expect(await recordedDurations(), [
      const Duration(minutes: 1),
      const Duration(minutes: 1),
    ]);
  });

  test('counts nothing for a page left by jumping ahead', () async {
    openBook();
    showPosition(0.10);
    passTime(const Duration(minutes: 2));
    showPosition(0.50, isJump: true);
    readPage(const Duration(minutes: 1), nextPosition: 0.51);
    closeBook();

    expect(await recordedDurations(), [const Duration(minutes: 1)]);
    expect(sessions.addedSessions.single.startProgress, 0.50);
  });

  test('ignores repeated reports of the same place', () async {
    openBook();
    showPosition(0.10);
    passTime(const Duration(seconds: 30));
    showPosition(0.10);
    readPage(const Duration(seconds: 30), nextPosition: 0.11);
    closeBook();

    expect(await recordedDurations(), [const Duration(minutes: 1)]);
  });

  test('counts scrolling forward like turning pages', () async {
    openBook();
    showPosition(0.100);
    readPage(const Duration(seconds: 20), nextPosition: 0.102);
    readPage(const Duration(seconds: 25), nextPosition: 0.105);
    readPage(const Duration(seconds: 15), nextPosition: 0.107);
    closeBook();

    expect(await recordedDurations(), [const Duration(minutes: 1)]);
  });

  test('stops counting while the app is in the background', () async {
    openBook();
    showPosition(0.10);
    readPage(const Duration(minutes: 1), nextPosition: 0.11);
    passTime(const Duration(seconds: 30));
    sessionTracker.pause();
    passTime(const Duration(hours: 1));
    sessionTracker.resume();
    readPage(const Duration(minutes: 2), nextPosition: 0.12);
    closeBook();

    expect(await recordedDurations(), [
      const Duration(minutes: 1),
      const Duration(minutes: 2),
    ]);
  });

  test('records nothing when no book is open', () async {
    sessionTracker.resume();
    passTime(const Duration(minutes: 3));
    sessionTracker.pause();

    expect(await recordedDurations(), isEmpty);
  });

  test('announces each session after it is saved', () async {
    final announcedSessions = sessionTracker.recordedSessions.toList();

    openBook();
    showPosition(0.10);
    readPage(const Duration(minutes: 1), nextPosition: 0.11);
    closeBook();
    await sessionTracker.dispose();

    expect(
      (await announcedSessions).single.duration,
      const Duration(minutes: 1),
    );
  });

  group('skimming', () {
    const wordsPerPage = 250;
    const chapterWordCount = 50 * wordsPerPage;

    void showPage(int pageIndex, {int chapterIndex = 0}) => readerEvents.add(
      PositionChanged(
        Locator(
          bookId: 'walden',
          chapterIndex: chapterIndex,
          chapterProgression: pageIndex / 50,
          bookProgression: chapterIndex / 10 + pageIndex / 500,
          chapterWords: const ChapterWords(
            wordsBeforePosition: 0,
            wordCount: chapterWordCount,
          ).atWord(pageIndex * wordsPerPage),
        ),
      ),
    );

    void turnTo(int pageIndex, {required Duration after}) {
      passTime(after);
      showPage(pageIndex);
    }

    test('counts a page read at a fast but real pace', () async {
      openBook();
      showPage(0);
      turnTo(1, after: const Duration(seconds: 30));
      closeBook();

      expect(await recordedDurations(), [const Duration(seconds: 30)]);
    });

    test('counts nothing for a page turned too quickly to read', () async {
      openBook();
      showPage(0);
      turnTo(1, after: const Duration(seconds: 30));
      turnTo(2, after: const Duration(seconds: 5));
      turnTo(3, after: const Duration(seconds: 40));
      closeBook();

      expect(await recordedDurations(), [
        const Duration(seconds: 30),
        const Duration(seconds: 40),
      ]);
      expect(sessions.addedSessions.last.startProgress, closeTo(2 / 500, 1e-9));
    });

    test('counts nothing when flipping through a book', () async {
      openBook();
      showPage(0);
      for (var pageIndex = 1; pageIndex <= 40; pageIndex++) {
        turnTo(pageIndex, after: const Duration(seconds: 2));
      }
      closeBook();

      expect(await recordedDurations(), isEmpty);
    });

    test(
      'lets time saved on a slow page cover one more page at most',
      () async {
        openBook();
        showPage(0);
        turnTo(1, after: const Duration(minutes: 3));
        turnTo(2, after: const Duration(seconds: 1));
        turnTo(3, after: const Duration(seconds: 1));
        turnTo(4, after: const Duration(seconds: 1));
        turnTo(5, after: const Duration(seconds: 1));
        closeBook();
        await recordedDurations();

        final session = sessions.addedSessions.single;
        expect(session.startProgress, 0);
        expect(session.endProgress, closeTo(2 / 500, 1e-9));
      },
    );

    test('counts smooth scrolling after reading the screen', () async {
      openBook();
      readerEvents.add(
        PositionChanged(
          const Locator(
            bookId: 'walden',
            chapterIndex: 0,
            chapterProgression: 0,
            bookProgression: 0,
            chapterWords: ChapterWords(wordsBeforePosition: 0, wordCount: 5000),
          ),
        ),
      );
      passTime(const Duration(seconds: 30));
      for (var step = 1; step <= 4; step++) {
        readerEvents.add(
          PositionChanged(
            Locator(
              bookId: 'walden',
              chapterIndex: 0,
              chapterProgression: step / 100,
              bookProgression: step / 1000,
              chapterWords: ChapterWords(
                wordsBeforePosition: step * 60,
                wordCount: 5000,
              ),
            ),
          ),
        );
        passTime(const Duration(milliseconds: 250));
      }
      closeBook();
      await recordedDurations();

      expect(sessions.addedSessions.single.endProgress, closeTo(0.004, 1e-9));
    });

    test(
      'counts the words left in a chapter when moving to the next',
      () async {
        openBook();
        showPage(49);
        passTime(const Duration(seconds: 10));
        showPage(0, chapterIndex: 1);
        closeBook();

        expect(await recordedDurations(), isEmpty);
      },
    );

    test('allows a long page enough time', () async {
      openBook();
      readerEvents.add(
        PositionChanged(
          const Locator(
            bookId: 'walden',
            chapterIndex: 0,
            chapterProgression: 0,
            bookProgression: 0,
            chapterWords: ChapterWords(wordsBeforePosition: 0, wordCount: 9000),
          ),
        ),
      );
      passTime(const Duration(minutes: 2));
      readerEvents.add(
        PositionChanged(
          const Locator(
            bookId: 'walden',
            chapterIndex: 0,
            chapterProgression: 0.1,
            bookProgression: 0.01,
            chapterWords: ChapterWords(
              wordsBeforePosition: 900,
              wordCount: 9000,
            ),
          ),
        ),
      );
      closeBook();

      expect(await recordedDurations(), [const Duration(minutes: 2)]);
    });
  });
}
