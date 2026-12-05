import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/reader/domain/models/goal_reached.dart';
import 'package:lucerna/features/routine/data/services/daily_goal_watcher.dart';
import 'package:lucerna/features/routine/domain/models/reading_session.dart';

import '../../../../support/in_memory_session_repository.dart';
import '../../../../support/in_memory_settings_repository.dart';

void main() {
  final evening = DateTime(2026, 12, 4, 20);
  late StreamController<ReadingSession> sessionsInProgress;
  late InMemorySessionRepository sessions;
  late DailyGoalWatcher watcher;
  late List<GoalReached> goalsReached;

  setUp(() {
    sessionsInProgress = StreamController<ReadingSession>.broadcast();
    sessions = InMemorySessionRepository({
      DateTime(2026, 12, 2): 60,
      DateTime(2026, 12, 3): 70,
      DateTime(2026, 12, 4): 40,
    });
    watcher = DailyGoalWatcher(
      sessionsInProgress.stream,
      sessions,
      InMemorySettingsRepository(storedDailyGoalMinutes: 60),
      clock: () => evening,
    );
    goalsReached = [];
    watcher.goalsReached.listen(goalsReached.add);
  });

  tearDown(() async {
    await watcher.dispose();
    await sessionsInProgress.close();
  });

  Future<void> readUntilNow(Duration readingTime) async {
    sessionsInProgress.add(
      ReadingSession(
        bookId: 'walden',
        startedAt: evening.subtract(readingTime),
        endedAt: evening,
        startProgress: 0.30,
        endProgress: 0.38,
      ),
    );
    await pumpEventQueue();
  }

  test('says nothing while today\'s goal is not reached', () async {
    await readUntilNow(const Duration(minutes: 19));

    expect(goalsReached, isEmpty);
  });

  test('announces the goal once when this reading reaches it', () async {
    await readUntilNow(const Duration(minutes: 20));
    await readUntilNow(const Duration(minutes: 25));

    expect(goalsReached, hasLength(1));
    final goalReached = goalsReached.single;
    expect(goalReached.minutesReadToday, 60);
    expect(goalReached.streakDays, 3);
    expect(goalReached.progressGainedToday, closeTo(0.08, 1e-9));
  });

  test('says nothing when the goal was reached before this reading', () async {
    sessions.reportedMinutesByDay[DateTime(2026, 12, 4)] = 60;

    await readUntilNow(const Duration(minutes: 5));

    expect(goalsReached, isEmpty);
  });

  test('counts only the part of a reading after midnight', () async {
    sessions.reportedMinutesByDay[DateTime(2026, 12, 4)] = 0;
    watcher = DailyGoalWatcher(
      sessionsInProgress.stream,
      sessions,
      InMemorySettingsRepository(storedDailyGoalMinutes: 60),
      clock: () => DateTime(2026, 12, 4, 0, 30),
    );
    final reachedAfterMidnight = <GoalReached>[];
    watcher.goalsReached.listen(reachedAfterMidnight.add);

    sessionsInProgress.add(
      ReadingSession(
        bookId: 'walden',
        startedAt: DateTime(2026, 12, 3, 23, 20),
        endedAt: DateTime(2026, 12, 4, 0, 30),
        startProgress: 0.30,
        endProgress: 0.38,
      ),
    );
    await pumpEventQueue();

    expect(reachedAfterMidnight, isEmpty);
  });
}
