import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/routine/domain/models/routine_stats.dart';

void main() {
  final today = DateTime(2026, 11, 29);
  DateTime daysBeforeToday(int daysAgo) =>
      DateTime(today.year, today.month, today.day - daysAgo);

  RoutineStats statsFor(
    Map<DateTime, int> minutesByDay, {
    int goalMinutes = 10,
  }) => RoutineStats.fromMinutesByDay(
    minutesByDay: minutesByDay,
    goalMinutes: goalMinutes,
    today: today,
  );

  test('counts today in the streak once the goal is met', () {
    final stats = statsFor({
      daysBeforeToday(0): 12,
      daysBeforeToday(1): 10,
      daysBeforeToday(2): 30,
      daysBeforeToday(4): 30,
    });

    expect(stats.streakDays, 3);
    expect(stats.hasMetGoalToday, isTrue);
  });

  test('keeps yesterday\'s streak while today is still short of the goal', () {
    final stats = statsFor({
      daysBeforeToday(0): 4,
      daysBeforeToday(1): 15,
      daysBeforeToday(2): 15,
    });

    expect(stats.streakDays, 2);
    expect(stats.todayMinutes, 4);
    expect(stats.hasMetGoalToday, isFalse);
  });

  test('has no streak after a missed day', () {
    final stats = statsFor({daysBeforeToday(2): 60});

    expect(stats.streakDays, 0);
  });

  test('lists the last seven days oldest first', () {
    final stats = statsFor({daysBeforeToday(6): 1, daysBeforeToday(0): 7});

    expect(stats.minutesForLastSevenDays, [1, 0, 0, 0, 0, 0, 7]);
  });

  test('raises a goal below the minimum to the minimum', () {
    final stats = statsFor({}, goalMinutes: 0);

    expect(stats.goalMinutes, RoutineStats.minimumGoalMinutes);
    expect(stats.hasMetGoalToday, isFalse);
  });

  test('crosses month boundaries', () {
    final firstOfMonth = DateTime(2026, 12, 1);
    final stats = RoutineStats.fromMinutesByDay(
      minutesByDay: {
        firstOfMonth: 10,
        DateTime(2026, 11, 30): 10,
        DateTime(2026, 11, 29): 10,
      },
      goalMinutes: 10,
      today: firstOfMonth,
    );

    expect(stats.streakDays, 3);
  });

  test('reports what is left of today and how far along the goal is', () {
    final stats = statsFor({daysBeforeToday(0): 4});

    expect(stats.minutesLeftToday, 6);
    expect(stats.todayGoalProgress, 0.4);
  });

  test('never reports negative minutes left or progress past the goal', () {
    final stats = statsFor({daysBeforeToday(0): 25});

    expect(stats.minutesLeftToday, 0);
    expect(stats.todayGoalProgress, 1);
  });

  test('lists the dates of the last seven days ending today', () {
    final stats = statsFor({});

    expect(stats.lastSevenDays.first, DateTime(2026, 11, 23));
    expect(stats.lastSevenDays.last, DateTime(2026, 11, 29));
  });
}
