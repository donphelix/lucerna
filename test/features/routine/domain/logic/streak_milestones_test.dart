import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/routine/domain/logic/streak_milestones.dart';
import 'package:lucerna/features/routine/domain/models/routine_stats.dart';
import 'package:lucerna/features/routine/domain/models/streak_milestone.dart';

void main() {
  final today = DateTime(2026, 12, 4, 21);

  RoutineStats statsAfterDaysMeetingGoal(
    int days, {
    bool includingToday = true,
  }) => RoutineStats.fromMinutesByDay(
    minutesByDay: {
      for (
        int daysAgo = includingToday ? 0 : 1;
        daysAgo < days + (includingToday ? 0 : 1);
        daysAgo++
      )
        DateTime(today.year, today.month, today.day - daysAgo): 60,
    },
    goalMinutes: 60,
    today: today,
  );

  test('reaches nothing before three days', () {
    expect(
      StreakMilestones.newlyReached(statsAfterDaysMeetingGoal(2), const []),
      isEmpty,
    );
  });

  test('reaches three days on the third day of the streak', () {
    final reached = StreakMilestones.newlyReached(
      statsAfterDaysMeetingGoal(3),
      const [],
    );

    expect(reached.single.days, 3);
    expect(reached.single.reachedOn, DateTime(2026, 12, 4));
    expect(reached.single.isSeen, isFalse);
  });

  test('dates each milestone of a long streak by when it was reached', () {
    final reached = StreakMilestones.newlyReached(
      statsAfterDaysMeetingGoal(8, includingToday: false),
      const [],
    );

    expect([for (final milestone in reached) milestone.days], [3, 7]);
    expect(reached.first.reachedOn, DateTime(2026, 11, 28));
    expect(reached.last.reachedOn, DateTime(2026, 12, 2));
  });

  test('does not reach a milestone twice in one streak', () {
    final reached = StreakMilestones.newlyReached(
      statsAfterDaysMeetingGoal(4),
      [StreakMilestone(days: 3, reachedOn: DateTime(2026, 12, 3))],
    );

    expect(reached, isEmpty);
  });

  test('reaches a milestone again in a new streak', () {
    final reached = StreakMilestones.newlyReached(
      statsAfterDaysMeetingGoal(3),
      [StreakMilestone(days: 3, reachedOn: DateTime(2026, 11, 10))],
    );

    expect(reached.single.reachedOn, DateTime(2026, 12, 4));
  });
}
