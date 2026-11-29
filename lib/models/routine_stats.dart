import 'dart:math';

class RoutineStats {
  const RoutineStats({
    required this.goalMinutes,
    required this.todayMinutes,
    required this.streakDays,
    required this.minutesForLastSevenDays,
  });

  factory RoutineStats.fromMinutesByDay({
    required Map<DateTime, int> minutesByDay,
    required int goalMinutes,
    required DateTime today,
  }) {
    final effectiveGoalMinutes = max(goalMinutes, minimumGoalMinutes);

    int minutesReadDaysAgo(int daysAgo) =>
        minutesByDay[DateTime(today.year, today.month, today.day - daysAgo)] ??
        0;

    bool metGoalDaysAgo(int daysAgo) =>
        minutesReadDaysAgo(daysAgo) >= effectiveGoalMinutes;

    final hasMetGoalToday = metGoalDaysAgo(0);
    final streakCountingStartsDaysAgo = hasMetGoalToday ? 0 : 1;
    var streakDays = 0;
    while (metGoalDaysAgo(streakCountingStartsDaysAgo + streakDays)) {
      streakDays++;
    }

    return RoutineStats(
      goalMinutes: effectiveGoalMinutes,
      todayMinutes: minutesReadDaysAgo(0),
      streakDays: streakDays,
      minutesForLastSevenDays: [
        for (var daysAgo = daysInWeek - 1; daysAgo >= 0; daysAgo--)
          minutesReadDaysAgo(daysAgo),
      ],
    );
  }

  static const minimumGoalMinutes = 1;
  static const daysInWeek = 7;

  final int goalMinutes;
  final int todayMinutes;
  final int streakDays;
  final List<int> minutesForLastSevenDays;

  bool get hasMetGoalToday => todayMinutes >= goalMinutes;
}
