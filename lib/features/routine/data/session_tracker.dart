import 'dart:async';

import 'package:lucerna/features/reader/domain/reader_event.dart';
import 'package:lucerna/features/routine/domain/reading_session.dart';
import 'package:lucerna/features/routine/domain/session_repository.dart';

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

  final SessionRepository _sessions;
  final DateTime Function() _clock;
  final Duration longestCountedPage;
  final _recordedSessions = StreamController<ReadingSession>.broadcast();
  late final StreamSubscription<ReaderEvent> _readerEventsSubscription;
  Future<void> _previousRecording = Future.value();
  String? _openBookId;
  DateTime? _pageShownAt;
  double? _pageProgress;
  ReadingSession? _sessionInProgress;

  Stream<ReadingSession> get recordedSessions => _recordedSessions.stream;

  void pause() {
    _finishSession();
    _pageShownAt = null;
  }

  void resume() {
    if (_openBookId != null) _pageShownAt = _clock();
  }

  Future<void> dispose() async {
    await _readerEventsSubscription.cancel();
    _finishSession();
    await _previousRecording;
    await _recordedSessions.close();
  }

  void _onReaderEvent(ReaderEvent event) {
    switch (event) {
      case BookOpened(:final bookId):
        _finishSession();
        _openBookId = bookId;
        _pageShownAt = _clock();
        _pageProgress = null;
      case PositionChanged(:final locator, :final isJump):
        _onPositionChanged(locator.bookProgression, isJump: isJump);
      case BookClosed():
        _finishSession();
        _openBookId = null;
        _pageShownAt = null;
        _pageProgress = null;
    }
  }

  void _onPositionChanged(double newProgress, {required bool isJump}) {
    final leftProgress = _pageProgress;
    final leftPageShownAt = _pageShownAt;
    final hasStayedInPlace = !isJump && newProgress == leftProgress;
    if (hasStayedInPlace) return;

    final hasMovedForward =
        !isJump && leftProgress != null && newProgress > leftProgress;
    if (hasMovedForward && leftPageShownAt != null) {
      _countPage(leftPageShownAt, leftProgress, newProgress);
    } else {
      _finishSession();
    }
    _pageProgress = newProgress;
    _pageShownAt = _clock();
  }

  void _countPage(
    DateTime pageShownAt,
    double progressOnPage,
    double progressAfterPage,
  ) {
    final bookId = _openBookId;
    if (bookId == null) return;
    final now = _clock();
    final latestCountedMoment = pageShownAt.add(longestCountedPage);
    final wasPageTooLong = now.isAfter(latestCountedMoment);
    final sessionInProgress = _sessionInProgress;
    _sessionInProgress = ReadingSession(
      bookId: bookId,
      startedAt: sessionInProgress?.startedAt ?? pageShownAt,
      startProgress: sessionInProgress?.startProgress ?? progressOnPage,
      endedAt: wasPageTooLong ? latestCountedMoment : now,
      endProgress: progressAfterPage,
    );
    if (wasPageTooLong) _finishSession();
  }

  void _finishSession() {
    final session = _sessionInProgress;
    _sessionInProgress = null;
    if (session != null && session.duration > Duration.zero) _record(session);
  }

  void _record(ReadingSession session) {
    _previousRecording = _previousRecording
        .then((_) => _sessions.add(session))
        .then((_) => _announce(session))
        .onError<Exception>(_keepRecordingAfterFailedSave);
  }

  void _announce(ReadingSession session) {
    if (!_recordedSessions.isClosed) _recordedSessions.add(session);
  }

  static void _keepRecordingAfterFailedSave(
    Exception failure,
    StackTrace stackTrace,
  ) {}
}
