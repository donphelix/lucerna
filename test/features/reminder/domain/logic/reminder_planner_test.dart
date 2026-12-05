import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/features/reminder/domain/logic/reminder_planner.dart';

void main() {
  const evening = ReminderSettings(isEnabled: true);
  final timeMachine = Book(
    id: 'time-machine',
    title: 'The Time Machine',
    author: 'H. G. Wells',
    formatId: 'epub',
    addedAt: DateTime(2026),
  );

  test('plans nothing while the reminder is off', () {
    final reminders = ReminderPlanner.plan(
      settings: const ReminderSettings(),
      now: DateTime(2026, 12, 1, 9),
      minutesReadToday: 0,
      dailyGoalMinutes: 180,
    );

    expect(reminders, isEmpty);
  });

  test('reminds today with the time left, then each day after', () {
    final reminders = ReminderPlanner.plan(
      settings: evening,
      now: DateTime(2026, 12, 1, 9),
      minutesReadToday: 50,
      dailyGoalMinutes: 180,
      currentBook: timeMachine,
    );

    expect(reminders, hasLength(1 + ReminderPlanner.daysPlannedAhead));
    final [today, tomorrow, ...] = reminders;
    expect(today.showAt, DateTime(2026, 12, 1, 19));
    expect(
      today.message,
      '2 h 10 min left to reach today\'s 3 h goal. '
      'Continue The Time Machine?',
    );
    expect(today.bookId, 'time-machine');
    expect(tomorrow.showAt, DateTime(2026, 12, 2, 19));
    expect(
      tomorrow.message,
      '3 h left to reach today\'s 3 h goal. Continue The Time Machine?',
    );
    expect(reminders.last.showAt, DateTime(2026, 12, 15, 19));
  });

  test('skips today once the goal is reached', () {
    final reminders = ReminderPlanner.plan(
      settings: evening,
      now: DateTime(2026, 12, 1, 9),
      minutesReadToday: 180,
      dailyGoalMinutes: 180,
    );

    expect(reminders, hasLength(ReminderPlanner.daysPlannedAhead));
    expect(reminders.first.showAt, DateTime(2026, 12, 2, 19));
  });

  test('skips today once the reminder time has passed', () {
    final reminders = ReminderPlanner.plan(
      settings: evening,
      now: DateTime(2026, 12, 1, 19, 30),
      minutesReadToday: 0,
      dailyGoalMinutes: 60,
    );

    expect(reminders.first.showAt, DateTime(2026, 12, 2, 19));
  });

  test('plans across the end of a month at the chosen time', () {
    final reminders = ReminderPlanner.plan(
      settings: const ReminderSettings(
        isEnabled: true,
        minutesAfterMidnight: 7 * 60 + 45,
      ),
      now: DateTime(2026, 11, 30, 21),
      minutesReadToday: 0,
      dailyGoalMinutes: 60,
    );

    expect(reminders.first.showAt, DateTime(2026, 12, 1, 7, 45));
  });

  test('without a book being read, only the time left is mentioned', () {
    final reminders = ReminderPlanner.plan(
      settings: evening,
      now: DateTime(2026, 12, 1, 9),
      minutesReadToday: 15,
      dailyGoalMinutes: 60,
    );

    expect(reminders.first.message, '45 min left to reach today\'s 1 h goal.');
    expect(reminders.first.bookId, isNull);
  });
}
