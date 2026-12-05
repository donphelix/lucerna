import 'dart:async';
import 'dart:math';

import 'package:lucerna/core/settings/repositories/settings_repository.dart';
import 'package:lucerna/features/reader/domain/interfaces/goal_celebrations.dart';
import 'package:lucerna/features/reader/domain/models/goal_reached.dart';
import 'package:lucerna/features/routine/domain/interfaces/session_repository.dart';
import 'package:lucerna/features/routine/domain/models/reading_session.dart';
import 'package:lucerna/features/routine/domain/models/routine_stats.dart';

class DailyGoalWatcher implements GoalCelebrations {
  DailyGoalWatcher(
    Stream<ReadingSession> sessionsInProgress,
    this._sessions,
    this._settings, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _sessionsInProgressSubscription = sessionsInProgress.listen(
      (sessionInProgress) => _previousCheck = _previousCheck
          .then((_) => _checkGoal(sessionInProgress))
          .onError<Exception>(_checkAgainAtTheNextPage),
    );
  }

  static const _streakHistoryLength = Duration(days: 366);

  final SessionRepository _sessions;
  final SettingsRepository _settings;
  final DateTime Function() _clock;
  final _goalsReached = StreamController<GoalReached>.broadcast();
  late final StreamSubscription<ReadingSession> _sessionsInProgressSubscription;
  Future<void> _previousCheck = Future.value();
  DateTime? _celebratedDay;

  @override
  Stream<GoalReached> get goalsReached => _goalsReached.stream;

  Future<void> dispose() async {
    await _sessionsInProgressSubscription.cancel();
    await _previousCheck;
    await _goalsReached.close();
  }

  Future<void> _checkGoal(ReadingSession sessionInProgress) async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    if (_celebratedDay == today) {
      return;
    }
    final goalMinutes = await _settings.dailyGoalMinutes();
    final minutesRecordedToday =
        (await _sessions.minutesByDay(since: today))[today] ?? 0;
    final wasGoalReachedBeforeThisSession = minutesRecordedToday >= goalMinutes;
    if (wasGoalReachedBeforeThisSession) {
      return;
    }

    final minutesByDay = await _sessions.minutesByDay(
      since: now.subtract(_streakHistoryLength),
    );
    final stats = RoutineStats.fromMinutesByDay(
      minutesByDay: {
        ...minutesByDay,
        today:
            minutesRecordedToday +
            _readingTimeSince(today, sessionInProgress).inMinutes,
      },
      goalMinutes: goalMinutes,
      today: now,
    );
    if (!stats.hasMetGoalToday) {
      return;
    }

    _celebratedDay = today;
    _goalsReached.add(
      GoalReached(
        minutesReadToday: stats.todayMinutes,
        progressGainedToday:
            await _sessions.progressGainedSince(today) +
            sessionInProgress.progressGained,
        streakDays: stats.streakDays,
      ),
    );
  }

  static Duration _readingTimeSince(DateTime start, ReadingSession session) {
    final countedFrom = session.startedAt.isAfter(start)
        ? session.startedAt
        : start;
    return Duration(
      microseconds: max(
        session.endedAt.difference(countedFrom).inMicroseconds,
        0,
      ),
    );
  }

  static void _checkAgainAtTheNextPage(
    Exception failure,
    StackTrace stackTrace,
  ) {}
}
