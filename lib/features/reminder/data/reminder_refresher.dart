import 'dart:async';

import 'package:lucerna/core/settings/settings_repository.dart';
import 'package:lucerna/features/library/domain/book_repository.dart';
import 'package:lucerna/features/library/domain/current_book.dart';
import 'package:lucerna/features/reminder/domain/reminder_planner.dart';
import 'package:lucerna/features/reminder/domain/reminder_scheduler.dart';
import 'package:lucerna/features/routine/domain/session_repository.dart';

class ReminderRefresher {
  ReminderRefresher({
    required Iterable<Stream<void>> refreshRequests,
    required this._settings,
    required this._sessions,
    required this._books,
    required this._scheduler,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _refreshRequestsSubscriptions = [
      for (final refreshRequest in refreshRequests)
        refreshRequest.listen((_) => unawaited(refresh())),
    ];
  }

  final SettingsRepository _settings;
  final SessionRepository _sessions;
  final BookRepository _books;
  final ReminderScheduler _scheduler;
  final DateTime Function() _clock;
  late final List<StreamSubscription<void>> _refreshRequestsSubscriptions;
  Future<void> _previousRefresh = Future.value();

  Future<void> refresh() {
    _previousRefresh = _previousRefresh
        .then((_) => _refreshNow())
        .onError<Exception>(_tryAgainAtTheNextRefresh);
    return _previousRefresh;
  }

  Future<void> dispose() async {
    for (final subscription in _refreshRequestsSubscriptions) {
      await subscription.cancel();
    }
    await _previousRefresh;
  }

  Future<void> _refreshNow() async {
    final now = _clock();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final minutesByDay = await _sessions.minutesByDay(since: startOfToday);
    final reminders = ReminderPlanner.plan(
      settings: await _settings.reminderSettings(),
      now: now,
      minutesReadToday: minutesByDay[startOfToday] ?? 0,
      dailyGoalMinutes: await _settings.dailyGoalMinutes(),
      currentBook: CurrentBook.among(await _books.getAll()),
    );
    await _scheduler.replaceScheduledReminders(reminders);
  }

  static void _tryAgainAtTheNextRefresh(
    Exception failure,
    StackTrace stackTrace,
  ) {}
}
