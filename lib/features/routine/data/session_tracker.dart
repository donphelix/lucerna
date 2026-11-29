import 'dart:async';

import 'package:lucerna/features/reader/domain/reader_event.dart';
import 'package:lucerna/features/routine/domain/reading_session.dart';
import 'package:lucerna/features/routine/domain/session_repository.dart';

class SessionTracker {
  SessionTracker(
    Stream<ReaderEvent> readerEvents,
    this._sessions, {
    DateTime Function()? clock,
    this.idleLimit = defaultIdleLimit,
    this.shortestRecordedSession = defaultShortestRecordedSession,
  }) : _clock = clock ?? DateTime.now {
    _readerEventsSubscription = readerEvents.listen(_onReaderEvent);
  }

  static const defaultIdleLimit = Duration(minutes: 5);
  static const defaultShortestRecordedSession = Duration(seconds: 10);

  final SessionRepository _sessions;
  final DateTime Function() _clock;
  final Duration idleLimit;
  final Duration shortestRecordedSession;
  final _recordedSessions = StreamController<ReadingSession>.broadcast();
  late final StreamSubscription<ReaderEvent> _readerEventsSubscription;
  Future<void> _previousRecording = Future.value();
  String? _openBookId;
  DateTime? _sessionStartedAt;
  DateTime? _lastActivityAt;

  Stream<ReadingSession> get recordedSessions => _recordedSessions.stream;

  void pause() => _finishSession();

  void resume() {
    if (_openBookId != null) _startSession();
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
        _openBookId = bookId;
        _startSession();
      case PositionChanged():
        _recordActivity();
      case BookClosed():
        _finishSession();
        _openBookId = null;
    }
  }

  void _recordActivity() {
    final lastActivityAt = _lastActivityAt;
    if (_sessionStartedAt == null || lastActivityAt == null) {
      _startSession();
    } else if (_clock().difference(lastActivityAt) > idleLimit) {
      _finishSession();
      _startSession();
    } else {
      _lastActivityAt = _clock();
    }
  }

  void _startSession() => _sessionStartedAt = _lastActivityAt = _clock();

  void _finishSession() {
    final bookId = _openBookId;
    final sessionStartedAt = _sessionStartedAt;
    final lastActivityAt = _lastActivityAt;
    _sessionStartedAt = null;
    _lastActivityAt = null;
    if (bookId == null || sessionStartedAt == null || lastActivityAt == null) {
      return;
    }
    final latestCountedMoment = lastActivityAt.add(idleLimit);
    final now = _clock();
    final session = ReadingSession(
      bookId: bookId,
      startedAt: sessionStartedAt,
      endedAt: now.isBefore(latestCountedMoment) ? now : latestCountedMoment,
    );
    if (session.duration >= shortestRecordedSession) _record(session);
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
