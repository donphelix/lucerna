import 'package:lucerna/features/routine/domain/models/routine_stats.dart';
import 'package:lucerna/features/routine/domain/models/streak_milestone.dart';

abstract final class StreakMilestones {
  static List<StreakMilestone> newlyReached(
    RoutineStats stats,
    List<StreakMilestone> recordedMilestones,
  ) {
    if (stats.streakDays == 0) {
      return const [];
    }
    final lastStreakDay = stats.hasMetGoalToday
        ? stats.today
        : _daysAfter(stats.today, -1);
    final firstStreakDay = _daysAfter(lastStreakDay, 1 - stats.streakDays);
    bool isRecordedInThisStreak(int milestoneDays) => recordedMilestones.any(
      (recorded) =>
          recorded.days == milestoneDays &&
          !recorded.reachedOn.isBefore(firstStreakDay),
    );
    return [
      for (final milestoneDays in StreakMilestone.milestoneDays)
        if (stats.streakDays >= milestoneDays &&
            !isRecordedInThisStreak(milestoneDays))
          StreakMilestone(
            days: milestoneDays,
            reachedOn: _daysAfter(firstStreakDay, milestoneDays - 1),
          ),
    ];
  }

  static DateTime _daysAfter(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);
}
