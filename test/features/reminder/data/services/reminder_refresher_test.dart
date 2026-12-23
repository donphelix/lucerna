import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/features/reminder/data/services/reminder_refresher.dart';
import 'package:lucerna/features/reminder/domain/logic/reminder_messages.dart';

import '../../../../support/fake_reminders.dart';
import '../../../../support/in_memory_book_repository.dart';
import '../../../../support/in_memory_session_repository.dart';
import '../../../../support/in_memory_settings_repository.dart';

void main() {
  final morning = DateTime(2026, 12, 1, 9);
  final timeMachine = Book(
    id: 'time-machine',
    title: 'The Time Machine',
    author: 'H. G. Wells',
    formatId: 'epub',
    addedAt: DateTime(2026),
    readingProgress: 0.4,
  );

  late FakeReminders reminders;
  late InMemorySettingsRepository settings;
  late InMemorySessionRepository sessions;
  late StreamController<void> refreshRequests;
  late ReminderRefresher refresher;

  setUp(() {
    reminders = FakeReminders();
    settings = InMemorySettingsRepository(
      storedDailyGoalMinutes: 180,
      storedReminderSettings: const ReminderSettings(
        isEnabled: true,
        remindsFromMorning: false,
      ),
    );
    sessions = InMemorySessionRepository({DateTime(2026, 12, 1): 50});
    refreshRequests = StreamController<void>.broadcast();
    refresher = ReminderRefresher(
      refreshRequests: [refreshRequests.stream],
      settings: settings,
      sessions: sessions,
      books: InMemoryBookRepository([timeMachine]),
      scheduler: reminders,
      clock: () => morning,
    );
  });

  tearDown(() async {
    await refresher.dispose();
    await refreshRequests.close();
  });

  test('schedules the reminders from today\'s reading', () async {
    await refresher.refresh();

    expect(
      reminders.scheduledReminders.first.message,
      ReminderMessages.daily(
        day: DateTime(2026, 12, 1),
        minutesLeft: 130,
        dailyGoalMinutes: 180,
        book: timeMachine,
      ),
    );
    expect(reminders.scheduledReminders.first.bookId, 'time-machine');
  });

  test('tells the evening reminder how long the streak is', () async {
    sessions.reportedMinutesByDay
      ..[DateTime(2026, 11, 30)] = 180
      ..[DateTime(2026, 11, 29)] = 200;

    await refresher.refresh();

    expect(
      reminders.scheduledReminders[1].title,
      ReminderMessages.streakTitle(2),
    );
  });

  test('refreshes when asked, with the reading done since', () async {
    await refresher.refresh();
    sessions.reportedMinutesByDay[DateTime(2026, 12, 1)] = 180;

    refreshRequests.add(null);
    await pumpEventQueue();

    expect(
      reminders.scheduledReminders.first.showAt,
      DateTime(2026, 12, 2, 19),
    );
  });

  test('cancels the reminders once turned off', () async {
    await refresher.refresh();
    settings.storedReminderSettings = const ReminderSettings();

    await refresher.refresh();

    expect(reminders.scheduledReminders, isEmpty);
  });
}
