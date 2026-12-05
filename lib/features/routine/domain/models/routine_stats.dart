import 'dart:math';

import 'package:lucerna/features/routine/domain/models/streak_milestone.dart';

class RoutineStats {
  const RoutineStats({
    required this.goalMinutes,
    required this.todayMinutes,
    required this.streakDays,
    required this.minutesForLastSevenDays,
    required this.today,
    this.progressGainedToday = 0,
    this.booksFinishedThisYear = 0,
    this.streakMilestones = const [],
  });

  factory RoutineStats.fromMinutesByDay({
    required Map<DateTime, int> minutesByDay,
    required int goalMinutes,
    required DateTime today,
    double progressGainedToday = 0,
    int booksFinishedThisYear = 0,
  }) {
    final effectiveGoalMinutes = max(goalMinutes, minimumGoalMinutes);
    final startOfToday = DateTime(today.year, today.month, today.day);

    int minutesReadDaysAgo(int daysAgo) =>
        minutesByDay[DateTime(today.year, today.month, today.day - daysAgo)] ??
        0;

    bool metGoalDaysAgo(int daysAgo) =>
        minutesReadDaysAgo(daysAgo) >= effectiveGoalMinutes;

    final hasMetGoalToday = metGoalDaysAgo(0);
    final streakCountingStartsDaysAgo = hasMetGoalToday ? 0 : 1;
    int streakDays = 0;
    while (metGoalDaysAgo(streakCountingStartsDaysAgo + streakDays)) {
      streakDays++;
    }

    return RoutineStats(
      goalMinutes: effectiveGoalMinutes,
      todayMinutes: minutesReadDaysAgo(0),
      streakDays: streakDays,
      minutesForLastSevenDays: [
        for (int daysAgo = daysInWeek - 1; daysAgo >= 0; daysAgo--)
          minutesReadDaysAgo(daysAgo),
      ],
      today: startOfToday,
      progressGainedToday: progressGainedToday,
      booksFinishedThisYear: booksFinishedThisYear,
    );
  }

  static const minimumGoalMinutes = 1;
  static const daysInWeek = 7;

  final int goalMinutes;
  final int todayMinutes;
  final int streakDays;
  final List<int> minutesForLastSevenDays;
  final DateTime today;
  final double progressGainedToday;
  final int booksFinishedThisYear;
  final List<StreakMilestone> streakMilestones;

  StreakMilestone? get newStreakMilestone => streakMilestones
      .where((milestone) => !milestone.isSeen)
      .fold<StreakMilestone?>(
        null,
        (longest, milestone) => longest == null || milestone.days > longest.days
            ? milestone
            : longest,
      );

  RoutineStats withStreakMilestones(List<StreakMilestone> milestones) =>
      RoutineStats(
        goalMinutes: goalMinutes,
        todayMinutes: todayMinutes,
        streakDays: streakDays,
        minutesForLastSevenDays: minutesForLastSevenDays,
        today: today,
        progressGainedToday: progressGainedToday,
        booksFinishedThisYear: booksFinishedThisYear,
        streakMilestones: milestones,
      );

  bool get hasMetGoalToday => todayMinutes >= goalMinutes;

  int get minutesLeftToday => max(goalMinutes - todayMinutes, 0);

  double get todayGoalProgress => min(todayMinutes / goalMinutes, 1);

  List<DateTime> get lastSevenDays => [
    for (int daysAgo = daysInWeek - 1; daysAgo >= 0; daysAgo--)
      DateTime(today.year, today.month, today.day - daysAgo),
  ];
}
