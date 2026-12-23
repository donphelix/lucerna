import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/features/reminder/domain/logic/reminder_messages.dart';
import 'package:lucerna/features/reminder/domain/logic/reminder_planner.dart';
import 'package:lucerna/features/reminder/domain/models/reminder.dart';

void main() {
  const evening = ReminderSettings(isEnabled: true, remindsFromMorning: false);
  const allDay = ReminderSettings(isEnabled: true);
  final morning = DateTime(2026, 12, 1, 9);
  final timeMachine = Book(
    id: 'time-machine',
    title: 'The Time Machine',
    author: 'H. G. Wells',
    formatId: 'epub',
    addedAt: DateTime(2026),
  );

  List<Reminder> plan({
    ReminderSettings settings = evening,
    DateTime? now,
    int minutesReadToday = 0,
    int dailyGoalMinutes = 60,
    int streakDaysBeforeToday = 0,
    Book? currentBook,
  }) => ReminderPlanner.plan(
    settings: settings,
    now: now ?? morning,
    minutesReadToday: minutesReadToday,
    dailyGoalMinutes: dailyGoalMinutes,
    streakDaysBeforeToday: streakDaysBeforeToday,
    currentBook: currentBook,
  );

  List<DateTime> timesOf(List<Reminder> reminders) => [
    for (final Reminder reminder in reminders) reminder.showAt,
  ];

  test('plans nothing while the reminder is off', () {
    expect(plan(settings: const ReminderSettings()), isEmpty);
  });

  test('reminds twice a day at first, then daily, then every other day, '
      'then pauses', () {
    final List<DateTime> times = timesOf(plan());

    expect(times, [
      DateTime(2026, 12, 1, 19),
      DateTime(2026, 12, 1, 22),
      DateTime(2026, 12, 2, 19),
      DateTime(2026, 12, 2, 22),
      DateTime(2026, 12, 3, 19),
      DateTime(2026, 12, 3, 22),
      for (int day = 4; day <= 8; day++) DateTime(2026, 12, day, 19),
      for (int day = 9; day <= 15; day += 2) DateTime(2026, 12, day, 19),
    ]);
  });

  test('tells today the time left and the book, varying by day', () {
    final [today, ...] = plan(
      minutesReadToday: 50,
      dailyGoalMinutes: 180,
      currentBook: timeMachine,
    );

    expect(today.title, ReminderMessages.readingTitle);
    expect(
      today.message,
      ReminderMessages.daily(
        day: DateTime(2026, 12, 1),
        minutesLeft: 130,
        dailyGoalMinutes: 180,
        book: timeMachine,
      ),
    );
    expect(today.bookId, 'time-machine');
  });

  test('warns in the evening when the streak is at risk', () {
    final [_, followUp, ...] = plan(
      minutesReadToday: 20,
      streakDaysBeforeToday: 5,
      currentBook: timeMachine,
    );

    expect(followUp.title, 'Keep your 5-day streak');
    expect(
      followUp.message,
      'It ends at midnight; 40 min of reading keeps it going. '
      'Continue The Time Machine?',
    );
  });

  test('without a streak, the evening reminder gives the time left', () {
    final [_, followUp, ...] = plan(minutesReadToday: 15);

    expect(followUp.title, ReminderMessages.followUpTitle);
    expect(followUp.message, '45 min left to reach today\'s 1 h goal.');
    expect(followUp.bookId, isNull);
  });

  test('skips today once the goal is reached, and counts it '
      'in tomorrow\'s streak', () {
    final List<Reminder> reminders = plan(
      minutesReadToday: 60,
      streakDaysBeforeToday: 5,
    );

    expect(reminders.first.showAt, DateTime(2026, 12, 2, 19));
    expect(reminders.first.title, ReminderMessages.readingTitle);
    expect(reminders[1].title, 'Keep your 6-day streak');
  });

  test('offers a fresh start after a day without reading', () {
    final List<Reminder> reminders = plan(
      streakDaysBeforeToday: 5,
      currentBook: timeMachine,
    );
    final Reminder tomorrow = reminders.firstWhere(
      (reminder) => reminder.showAt == DateTime(2026, 12, 2, 19),
    );
    final Reminder tomorrowEvening = reminders.firstWhere(
      (reminder) => reminder.showAt == DateTime(2026, 12, 2, 22),
    );

    expect(tomorrow.title, ReminderMessages.freshStartTitle);
    expect(
      tomorrow.message,
      ReminderMessages.freshStart(
        day: DateTime(2026, 12, 2),
        book: timeMachine,
      ),
    );
    expect(tomorrowEvening.title, ReminderMessages.followUpTitle);
  });

  test('the last reminder says they pause', () {
    final Reminder last = plan().last;

    expect(last.showAt, DateTime(2026, 12, 15, 19));
    expect(last.title, ReminderMessages.pausedTitle);
    expect(last.message, ReminderMessages.paused);
  });

  test('reminds only once a day when reminding again is off', () {
    final List<Reminder> reminders = plan(
      settings: const ReminderSettings(
        isEnabled: true,
        remindsAgain: false,
        remindsFromMorning: false,
      ),
    );

    expect(reminders.where((reminder) => reminder.showAt.hour != 19), isEmpty);
  });

  test('still reminds again today after the first reminder has passed', () {
    final List<Reminder> reminders = plan(now: DateTime(2026, 12, 1, 20));

    expect(reminders.first.showAt, DateTime(2026, 12, 1, 22));
  });

  test('reminds again no later than 22:30', () {
    final List<Reminder> reminders = plan(
      settings: const ReminderSettings(
        isEnabled: true,
        minutesAfterMidnight: 20 * 60 + 15,
        remindsFromMorning: false,
      ),
    );

    expect(reminders[1].showAt, DateTime(2026, 12, 1, 22, 30));
  });

  test('does not remind again when the reminder is too late in the day', () {
    final List<Reminder> reminders = plan(
      settings: const ReminderSettings(
        isEnabled: true,
        minutesAfterMidnight: 22 * 60,
        remindsFromMorning: false,
      ),
    );

    expect(reminders.where((reminder) => reminder.showAt.hour != 22), isEmpty);
  });

  test('reminds from the morning, less often as days pass', () {
    final List<DateTime> times = timesOf(
      plan(settings: allDay, now: DateTime(2026, 12, 1, 6)),
    );

    expect(times.where((time) => time.day == 1), [
      DateTime(2026, 12, 1, 7),
      DateTime(2026, 12, 1, 13),
      DateTime(2026, 12, 1, 19),
      DateTime(2026, 12, 1, 22),
    ]);
    expect(times.where((time) => time.hour == 7), [
      for (int day = 1; day <= 8; day++) DateTime(2026, 12, day, 7),
    ]);
    expect(times.where((time) => time.hour == 13), [
      for (int day = 1; day <= 3; day++) DateTime(2026, 12, day, 13),
    ]);
  });

  test('the morning reminder shows a quote and names the book', () {
    final [morningReminder, daytimeReminder, ...] = plan(
      settings: allDay,
      now: DateTime(2026, 12, 1, 6),
      currentBook: timeMachine,
    );

    expect(morningReminder.title, ReminderMessages.morningTitle);
    expect(
      morningReminder.message,
      ReminderMessages.morningQuote(
        day: DateTime(2026, 12, 1),
        book: timeMachine,
      ),
    );
    expect(morningReminder.bookId, 'time-machine');
    expect(daytimeReminder.title, ReminderMessages.daytimeTitle);
  });

  test('leaves out morning reminders that have passed', () {
    expect(plan(settings: allDay).first.showAt, DateTime(2026, 12, 1, 13));
  });

  test('is quiet for the rest of the day once the goal is reached', () {
    final List<Reminder> reminders = plan(
      settings: allDay,
      minutesReadToday: 60,
    );

    expect(reminders.first.showAt, DateTime(2026, 12, 2, 7));
  });

  test('drops the quotes that would crowd an early main reminder', () {
    List<int> hoursTodayWithMainReminderAt(int hour) => [
      for (final Reminder reminder in plan(
        settings: ReminderSettings(
          isEnabled: true,
          minutesAfterMidnight: hour * 60,
          remindsAgain: false,
        ),
        now: DateTime(2026, 12, 1, 5),
      ))
        if (reminder.showAt.day == 1) reminder.showAt.hour,
    ];

    expect(hoursTodayWithMainReminderAt(8), [8]);
    expect(hoursTodayWithMainReminderAt(10), [7, 10]);
    expect(hoursTodayWithMainReminderAt(11), [7, 9, 11]);
  });

  test('plans across the end of a month at the chosen time', () {
    final List<Reminder> reminders = plan(
      settings: const ReminderSettings(
        isEnabled: true,
        minutesAfterMidnight: 7 * 60 + 45,
      ),
      now: DateTime(2026, 11, 30, 21),
    );

    expect(reminders.first.showAt, DateTime(2026, 12, 1, 7, 45));
  });
}
