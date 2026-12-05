import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/reader/data/repositories/local_progress_repository.dart';
import 'package:lucerna/features/reader/data/repositories/local_reading_pace_repository.dart';
import 'package:lucerna/features/reader/data/services/no_goal_celebrations.dart';
import 'package:lucerna/features/reader/data/services/progress_saver.dart';
import 'package:lucerna/features/reader/data/services/reader_events.dart';
import 'package:lucerna/features/reader/domain/interfaces/goal_celebrations.dart';
import 'package:lucerna/features/reader/domain/interfaces/progress_repository.dart';
import 'package:lucerna/features/reader/domain/interfaces/reading_pace_repository.dart';
import 'package:lucerna/features/reader/domain/logic/time_left_estimator.dart';

final readerEventsProvider = Provider<ReaderEvents>((ref) {
  final readerEvents = ReaderEvents();
  ref.onDispose(readerEvents.dispose);
  return readerEvents;
});

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => LocalProgressRepository(ref.watch(databaseProvider)),
);

final progressSaverProvider = Provider<ProgressSaver>((ref) {
  final progressSaver = ProgressSaver(
    ref.watch(readerEventsProvider).stream,
    ref.watch(progressRepositoryProvider),
    saveNowRequests: ref.watch(appHiddenProvider),
  );
  ref.onDispose(progressSaver.dispose);
  return progressSaver;
});

final readingPaceRepositoryProvider = Provider<ReadingPaceRepository>(
  (ref) => LocalReadingPaceRepository(ref.watch(databaseProvider)),
);

final timeLeftEstimatorProvider = FutureProvider<TimeLeftEstimator>((
  ref,
) async {
  final closedBookSubscription = ref
      .watch(progressSaverProvider)
      .bookIdsSavedOnClose
      .listen((_) => ref.invalidateSelf());
  ref.onDispose(closedBookSubscription.cancel);
  final pace = await ref.watch(readingPaceRepositoryProvider).recentPace();
  final dailyGoalMinutes = await ref
      .watch(settingsRepositoryProvider)
      .dailyGoalMinutes();
  return TimeLeftEstimator(pace: pace, dailyGoalMinutes: dailyGoalMinutes);
});

final goalCelebrationsProvider = Provider<GoalCelebrations>(
  (ref) => const NoGoalCelebrations(),
);
