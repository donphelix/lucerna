import 'dart:math';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/features/reminder/domain/logic/reminder_messages.dart';
import 'package:lucerna/features/reminder/domain/models/reminder.dart';

abstract final class ReminderPlanner {
  static const daysPlannedAhead = 14;
  static const lastDayWithFollowUp = 2;
  static const lastDayWithDailyReminder = 7;
  static const lastDayWithDaytimeReminder = 2;
  static const daysBetweenLaterReminders = 2;
  static const followUpDelay = Duration(hours: 3);
  static const shortestGapAfterQuote = Duration(hours: 2);
  static const shortestFollowUpGap = Duration(hours: 1);
  static const latestFollowUpMinutesAfterMidnight =
      22 * Duration.minutesPerHour + 30;

  static List<Reminder> plan({
    required ReminderSettings settings,
    required DateTime now,
    required int minutesReadToday,
    required int dailyGoalMinutes,
    int streakDaysBeforeToday = 0,
    Book? currentBook,
  }) {
    if (!settings.isEnabled) {
      return const [];
    }
    final int minutesLeftToday = max(dailyGoalMinutes - minutesReadToday, 0);
    final bool hasMetGoalToday = minutesLeftToday == 0;
    final List<Reminder> reminders = [];
    for (int daysAhead = 0; daysAhead <= daysPlannedAhead; daysAhead++) {
      if (!_remindsOn(daysAhead) || (daysAhead == 0 && hasMetGoalToday)) {
        continue;
      }
      final DateTime day = DateTime(now.year, now.month, now.day + daysAhead);
      final int streakDays = switch (daysAhead) {
        0 => streakDaysBeforeToday,
        1 when hasMetGoalToday => streakDaysBeforeToday + 1,
        _ => 0,
      };
      final _ReminderDay reminderDay = _ReminderDay(
        day: day,
        daysAhead: daysAhead,
        minutesLeft: daysAhead == 0 ? minutesLeftToday : dailyGoalMinutes,
        dailyGoalMinutes: dailyGoalMinutes,
        streakDays: streakDays,
        book: currentBook,
      );
      final DateTime reminderTime = DateTime(
        day.year,
        day.month,
        day.day,
        settings.hour,
        settings.minute,
      );
      if (settings.remindsFromMorning) {
        reminders.addAll(
          _quoteReminders(
            reminderDay,
            morningTime: DateTime(
              day.year,
              day.month,
              day.day,
              settings.morningHour,
              settings.morningMinute,
            ),
            mainReminderTime: reminderTime,
          ).where((reminder) => reminder.showAt.isAfter(now)),
        );
      }
      if (reminderTime.isAfter(now)) {
        reminders.add(_mainReminder(reminderDay, reminderTime));
      }
      final DateTime followUpTime = _followUpTime(reminderTime);
      final bool hasFollowUp =
          settings.remindsAgain &&
          daysAhead <= lastDayWithFollowUp &&
          daysAhead < daysPlannedAhead &&
          followUpTime.difference(reminderTime) >= shortestFollowUpGap &&
          followUpTime.isAfter(now);
      if (hasFollowUp) {
        reminders.add(_followUpReminder(reminderDay, followUpTime));
      }
    }
    return reminders;
  }

  static bool _remindsOn(int daysAhead) =>
      daysAhead <= lastDayWithDailyReminder ||
      daysAhead % daysBetweenLaterReminders == 0;

  static List<Reminder> _quoteReminders(
    _ReminderDay reminderDay, {
    required DateTime morningTime,
    required DateTime mainReminderTime,
  }) {
    final Duration morningToMain = mainReminderTime.difference(morningTime);
    final Duration halfway = Duration(minutes: morningToMain.inMinutes ~/ 2);
    return [
      if (reminderDay.daysAhead <= lastDayWithDailyReminder &&
          morningToMain >= shortestGapAfterQuote)
        Reminder(
          showAt: morningTime,
          title: ReminderMessages.morningTitle,
          message: ReminderMessages.morningQuote(
            day: reminderDay.day,
            book: reminderDay.book,
          ),
          bookId: reminderDay.book?.id,
        ),
      if (reminderDay.daysAhead <= lastDayWithDaytimeReminder &&
          halfway >= shortestGapAfterQuote)
        Reminder(
          showAt: morningTime.add(halfway),
          title: ReminderMessages.daytimeTitle,
          message: ReminderMessages.daytimeQuote(
            day: reminderDay.day,
            book: reminderDay.book,
          ),
          bookId: reminderDay.book?.id,
        ),
    ];
  }

  static DateTime _followUpTime(DateTime reminderTime) {
    final DateTime delayed = reminderTime.add(followUpDelay);
    final DateTime latest = DateTime(
      reminderTime.year,
      reminderTime.month,
      reminderTime.day,
    ).add(const Duration(minutes: latestFollowUpMinutesAfterMidnight));
    return delayed.isAfter(latest) ? latest : delayed;
  }

  static Reminder _mainReminder(_ReminderDay reminderDay, DateTime showAt) {
    if (reminderDay.daysAhead == daysPlannedAhead) {
      return Reminder(
        showAt: showAt,
        title: ReminderMessages.pausedTitle,
        message: ReminderMessages.paused,
        bookId: reminderDay.book?.id,
      );
    }
    if (reminderDay.daysAhead > 0 && reminderDay.streakDays == 0) {
      return Reminder(
        showAt: showAt,
        title: ReminderMessages.freshStartTitle,
        message: ReminderMessages.freshStart(
          day: reminderDay.day,
          book: reminderDay.book,
        ),
        bookId: reminderDay.book?.id,
      );
    }
    return Reminder(
      showAt: showAt,
      title: ReminderMessages.readingTitle,
      message: ReminderMessages.daily(
        day: reminderDay.day,
        minutesLeft: reminderDay.minutesLeft,
        dailyGoalMinutes: reminderDay.dailyGoalMinutes,
        book: reminderDay.book,
      ),
      bookId: reminderDay.book?.id,
    );
  }

  static Reminder _followUpReminder(
    _ReminderDay reminderDay,
    DateTime showAt,
  ) => Reminder(
    showAt: showAt,
    title: reminderDay.streakDays > 0
        ? ReminderMessages.streakTitle(reminderDay.streakDays)
        : ReminderMessages.followUpTitle,
    message: ReminderMessages.followUp(
      streakDays: reminderDay.streakDays,
      minutesLeft: reminderDay.minutesLeft,
      dailyGoalMinutes: reminderDay.dailyGoalMinutes,
      book: reminderDay.book,
    ),
    bookId: reminderDay.book?.id,
  );
}

class _ReminderDay {
  const _ReminderDay({
    required this.day,
    required this.daysAhead,
    required this.minutesLeft,
    required this.dailyGoalMinutes,
    required this.streakDays,
    required this.book,
  });

  final DateTime day;
  final int daysAhead;
  final int minutesLeft;
  final int dailyGoalMinutes;
  final int streakDays;
  final Book? book;
}
