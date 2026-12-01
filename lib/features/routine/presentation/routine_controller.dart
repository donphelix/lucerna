import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/features/routine/domain/routine_stats.dart';
import 'package:lucerna/features/routine/routine_providers.dart';

final routineControllerProvider =
    AsyncNotifierProvider<RoutineController, RoutineStats>(
      RoutineController.new,
    );

class RoutineController extends AsyncNotifier<RoutineStats> {
  static const shortestGoalMinutes = 1;
  static const longestGoalMinutes = 600;
  static const suggestedGoalMinutes = [30, 60, 90, 120, 180, 240];
  static const _historyLength = Duration(days: 366);

  static List<int> goalChoicesIncluding(int currentGoalMinutes) =>
      {...suggestedGoalMinutes, currentGoalMinutes}.toList()..sort();

  @override
  Future<RoutineStats> build() async {
    final recordedSessionSubscription = ref
        .watch(sessionTrackerProvider)
        .recordedSessions
        .listen((_) => ref.invalidateSelf());
    ref.onDispose(recordedSessionSubscription.cancel);
    final appShownSubscription = ref
        .watch(appShownProvider)
        .listen((_) => ref.invalidateSelf());
    ref.onDispose(appShownSubscription.cancel);

    final today = ref.watch(clockProvider)();
    final minutesByDay = await ref
        .watch(sessionRepositoryProvider)
        .minutesByDay(since: today.subtract(_historyLength));
    final progressGainedToday = await ref
        .watch(sessionRepositoryProvider)
        .progressGainedSince(DateTime(today.year, today.month, today.day));
    final booksFinishedThisYear = await ref
        .watch(finishedBookCounterProvider)
        .booksFinishedSince(DateTime(today.year));
    final goalMinutes = await ref
        .watch(settingsRepositoryProvider)
        .dailyGoalMinutes();

    return RoutineStats.fromMinutesByDay(
      minutesByDay: minutesByDay,
      goalMinutes: goalMinutes,
      today: today,
      progressGainedToday: progressGainedToday,
      booksFinishedThisYear: booksFinishedThisYear,
    );
  }

  Future<void> setDailyGoal(int goalMinutes) async {
    await ref
        .read(settingsRepositoryProvider)
        .saveDailyGoalMinutes(
          goalMinutes.clamp(shortestGoalMinutes, longestGoalMinutes),
        );
    ref
      ..invalidate(timeLeftEstimatorProvider)
      ..invalidateSelf();
  }
}
