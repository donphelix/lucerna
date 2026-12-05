import 'dart:math';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/formatting/reading_time_format.dart';
import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/features/reminder/domain/models/reminder.dart';

abstract final class ReminderPlanner {
  static const title = 'Time to read';
  static const daysPlannedAhead = 14;

  static String message({
    required int minutesLeft,
    required int dailyGoalMinutes,
    Book? currentBook,
  }) {
    final timeLeft =
        '${ReadingTimeFormat.full(minutesLeft)} left to reach today\'s '
        '${ReadingTimeFormat.full(dailyGoalMinutes)} goal.';
    if (currentBook == null) {
      return timeLeft;
    }
    return '$timeLeft Continue ${currentBook.title}?';
  }

  static List<Reminder> plan({
    required ReminderSettings settings,
    required DateTime now,
    required int minutesReadToday,
    required int dailyGoalMinutes,
    Book? currentBook,
  }) {
    if (!settings.isEnabled) {
      return const [];
    }
    final minutesLeftToday = max(dailyGoalMinutes - minutesReadToday, 0);
    final todaysReminderTime = _reminderTimeOn(now, settings);
    final hasTodaysReminderToCome =
        minutesLeftToday > 0 && todaysReminderTime.isAfter(now);
    return [
      if (hasTodaysReminderToCome)
        _reminder(
          showAt: todaysReminderTime,
          minutesLeft: minutesLeftToday,
          dailyGoalMinutes: dailyGoalMinutes,
          currentBook: currentBook,
        ),
      for (int daysAhead = 1; daysAhead <= daysPlannedAhead; daysAhead++)
        _reminder(
          showAt: _reminderTimeOn(
            DateTime(now.year, now.month, now.day + daysAhead),
            settings,
          ),
          minutesLeft: dailyGoalMinutes,
          dailyGoalMinutes: dailyGoalMinutes,
          currentBook: currentBook,
        ),
    ];
  }

  static DateTime _reminderTimeOn(DateTime day, ReminderSettings settings) =>
      DateTime(day.year, day.month, day.day, settings.hour, settings.minute);

  static Reminder _reminder({
    required DateTime showAt,
    required int minutesLeft,
    required int dailyGoalMinutes,
    required Book? currentBook,
  }) => Reminder(
    showAt: showAt,
    title: title,
    message: message(
      minutesLeft: minutesLeft,
      dailyGoalMinutes: dailyGoalMinutes,
      currentBook: currentBook,
    ),
    bookId: currentBook?.id,
  );
}
