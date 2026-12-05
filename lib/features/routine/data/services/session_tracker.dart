import 'dart:async';
import 'dart:math';

import 'package:lucerna/features/reader/domain/models/reader_event.dart';
import 'package:lucerna/features/routine/domain/interfaces/session_repository.dart';
import 'package:lucerna/features/routine/domain/models/reading_session.dart';
import 'package:lucerna/formats/models/locator.dart';

class SessionTracker {
  SessionTracker(
    Stream<ReaderEvent> readerEvents,
    this._sessions, {
    DateTime Function()? clock,
    this.longestCountedPage = defaultLongestCountedPage,
  }) : _clock = clock ?? DateTime.now {
    _readerEventsSubscription = readerEvents.listen(_onReaderEvent);
  }

  static const defaultLongestCountedPage = Duration(minutes: 3);
  static const fastestReadingWordsPerMinute = 600;
  static const largestReadingAllowanceWords = 600;

  final SessionRepository _sessions;
  final DateTime Function() _clock;
  final Duration longestCountedPage;
  final _recordedSessions = StreamController<ReadingSession>.broadcast();
  final _sessionsInProgress = StreamController<ReadingSession>.broadcast();
  late final StreamSubscription<ReaderEvent> _readerEventsSubscription;
  Future<void> _previousRecording = Future.value();
  String? _openBookId;
  DateTime? _pageShownAt;
  Locator? _pagePosition;
  double _readingAllowanceWords = 0;
  ReadingSession? _sessionInProgress;

  Stream<ReadingSession> get recordedSessions => _recordedSessions.stream;

  Stream<ReadingSession> get sessionsInProgress => _sessionsInProgress.stream;

  void pause() {
    _stopCounting();
    _pageShownAt = null;
  }

  void resume() {
    if (_openBookId != null) {
      _pageShownAt = _clock();
    }
  }

  Future<void> dispose() async {
    await _readerEventsSubscription.cancel();
    _finishSession();
    await _previousRecording;
    await _recordedSessions.close();
    await _sessionsInProgress.close();
  }

  void _onReaderEvent(ReaderEvent event) {
    switch (event) {
      case BookOpened(:final bookId):
        _stopCounting();
        _openBookId = bookId;
        _pageShownAt = _clock();
        _pagePosition = null;
      case PositionChanged(:final locator, :final isJump):
        _onPositionChanged(locator, isJump: isJump);
      case BookClosed():
        _stopCounting();
        _openBookId = null;
        _pageShownAt = null;
        _pagePosition = null;
    }
  }

  void _onPositionChanged(Locator newPosition, {required bool isJump}) {
    final leftPosition = _pagePosition;
    final leftPageShownAt = _pageShownAt;
    final hasStayedInPlace =
        !isJump && newPosition.bookProgression == leftPosition?.bookProgression;
    if (hasStayedInPlace) {
      return;
    }

    final hasMovedForward =
        !isJump &&
        leftPosition != null &&
        newPosition.bookProgression > leftPosition.bookProgression;
    if (hasMovedForward && leftPageShownAt != null) {
      _readForward(leftPageShownAt, leftPosition, newPosition);
    } else {
      _stopCounting();
    }
    _pagePosition = newPosition;
    _pageShownAt = _clock();
  }

  void _readForward(
    DateTime pageShownAt,
    Locator leftPosition,
    Locator newPosition,
  ) {
    final now = _clock();
    final latestCountedMoment = pageShownAt.add(longestCountedPage);
    final wasPageTooLong = now.isAfter(latestCountedMoment);
    final countedUntil = wasPageTooLong ? latestCountedMoment : now;
    final wordsPassed = _wordsPassed(leftPosition, newPosition);
    if (wordsPassed != null &&
        !_hadTimeToRead(wordsPassed, countedUntil.difference(pageShownAt))) {
      _stopCounting();
      return;
    }
    _countPage(
      pageShownAt,
      countedUntil,
      leftPosition.bookProgression,
      newPosition.bookProgression,
    );
    if (wasPageTooLong) {
      _finishSession();
    }
  }

  bool _hadTimeToRead(int wordsPassed, Duration timeOnPage) {
    final wordsReadableInTime =
        timeOnPage.inMilliseconds *
        fastestReadingWordsPerMinute /
        Duration.millisecondsPerMinute;
    final allowanceWords = min(
      _readingAllowanceWords + wordsReadableInTime,
      max(largestReadingAllowanceWords, wordsPassed).toDouble(),
    );
    if (wordsPassed > allowanceWords) {
      return false;
    }
    _readingAllowanceWords = allowanceWords - wordsPassed;
    return true;
  }

  static int? _wordsPassed(Locator leftPosition, Locator newPosition) {
    final leftWords = leftPosition.chapterWords;
    final newWords = newPosition.chapterWords;
    if (leftWords == null || newWords == null) {
      return null;
    }
    if (newPosition.chapterIndex == leftPosition.chapterIndex) {
      return max(
        newWords.wordsBeforePosition - leftWords.wordsBeforePosition,
        0,
      );
    }
    if (newPosition.chapterIndex == leftPosition.chapterIndex + 1) {
      return leftWords.wordsAfterPosition + newWords.wordsBeforePosition;
    }
    return null;
  }

  void _countPage(
    DateTime pageShownAt,
    DateTime countedUntil,
    double progressOnPage,
    double progressAfterPage,
  ) {
    final bookId = _openBookId;
    if (bookId == null) {
      return;
    }
    final previousSessionInProgress = _sessionInProgress;
    final sessionInProgress = ReadingSession(
      bookId: bookId,
      startedAt: previousSessionInProgress?.startedAt ?? pageShownAt,
      startProgress: previousSessionInProgress?.startProgress ?? progressOnPage,
      endedAt: countedUntil,
      endProgress: progressAfterPage,
    );
    _sessionInProgress = sessionInProgress;
    _sessionsInProgress.add(sessionInProgress);
  }

  void _stopCounting() {
    _finishSession();
    _readingAllowanceWords = 0;
  }

  void _finishSession() {
    final session = _sessionInProgress;
    _sessionInProgress = null;
    if (session != null && session.duration > Duration.zero) {
      _record(session);
    }
  }

  void _record(ReadingSession session) {
    _previousRecording = _previousRecording
        .then((_) => _sessions.add(session))
        .then((_) => _announce(session))
        .onError<Exception>(_keepRecordingAfterFailedSave);
  }

  void _announce(ReadingSession session) {
    if (!_recordedSessions.isClosed) {
      _recordedSessions.add(session);
    }
  }

  static void _keepRecordingAfterFailedSave(
    Exception failure,
    StackTrace stackTrace,
  ) {}
}
