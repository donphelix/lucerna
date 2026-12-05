import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/features/routine/data/repositories/local_finished_book_counter.dart';
import 'package:lucerna/features/routine/data/repositories/local_session_repository.dart';
import 'package:lucerna/features/routine/data/repositories/local_streak_milestone_repository.dart';
import 'package:lucerna/features/routine/data/services/daily_goal_watcher.dart';
import 'package:lucerna/features/routine/data/services/session_tracker.dart';
import 'package:lucerna/features/routine/domain/interfaces/finished_book_counter.dart';
import 'package:lucerna/features/routine/domain/interfaces/session_repository.dart';
import 'package:lucerna/features/routine/domain/interfaces/streak_milestone_repository.dart';

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => LocalSessionRepository(ref.watch(databaseProvider)),
);

final streakMilestoneRepositoryProvider = Provider<StreakMilestoneRepository>(
  (ref) => LocalStreakMilestoneRepository(ref.watch(databaseProvider)),
);

final finishedBookCounterProvider = Provider<FinishedBookCounter>(
  (ref) => LocalFinishedBookCounter(ref.watch(databaseProvider)),
);

final sessionTrackerProvider = Provider<SessionTracker>((ref) {
  final sessionTracker = SessionTracker(
    ref.watch(readerEventsProvider).stream,
    ref.watch(sessionRepositoryProvider),
    clock: ref.watch(clockProvider),
  );
  final appLifecycleListener = AppLifecycleListener(
    onHide: sessionTracker.pause,
    onShow: sessionTracker.resume,
  );
  ref.onDispose(() {
    appLifecycleListener.dispose();
    unawaited(sessionTracker.dispose());
  });
  return sessionTracker;
});

final dailyGoalWatcherProvider = Provider<DailyGoalWatcher>((ref) {
  final dailyGoalWatcher = DailyGoalWatcher(
    ref.watch(sessionTrackerProvider).sessionsInProgress,
    ref.watch(sessionRepositoryProvider),
    ref.watch(settingsRepositoryProvider),
    clock: ref.watch(clockProvider),
  );
  ref.onDispose(() => unawaited(dailyGoalWatcher.dispose()));
  return dailyGoalWatcher;
});
