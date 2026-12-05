import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/library/library_providers.dart';
import 'package:lucerna/features/reminder/data/device/local_notification_reminders.dart';
import 'package:lucerna/features/reminder/data/services/reminder_refresher.dart';
import 'package:lucerna/features/reminder/domain/interfaces/reminder_scheduler.dart';
import 'package:lucerna/features/reminder/domain/interfaces/reminder_taps.dart';
import 'package:lucerna/features/routine/routine_providers.dart';

final _localNotificationRemindersProvider =
    Provider<LocalNotificationReminders>((ref) => LocalNotificationReminders());

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => ref.watch(_localNotificationRemindersProvider),
);

final reminderTapsProvider = Provider<ReminderTaps>(
  (ref) => ref.watch(_localNotificationRemindersProvider),
);

final reminderRefresherProvider = Provider<ReminderRefresher>((ref) {
  final reminderRefresher = ReminderRefresher(
    refreshRequests: [
      ref.watch(sessionTrackerProvider).recordedSessions,
      ref.watch(appHiddenProvider),
    ],
    settings: ref.watch(settingsRepositoryProvider),
    sessions: ref.watch(sessionRepositoryProvider),
    books: ref.watch(bookRepositoryProvider),
    scheduler: ref.watch(reminderSchedulerProvider),
    clock: ref.watch(clockProvider),
  );
  unawaited(reminderRefresher.refresh());
  ref.onDispose(() => unawaited(reminderRefresher.dispose()));
  return reminderRefresher;
});

final tappedReminderBooksProvider = StreamProvider<Book>((ref) async* {
  final books = ref.watch(bookRepositoryProvider);
  await for (final bookId in ref.watch(reminderTapsProvider).tappedBookIds) {
    final tappedBook = await books.findById(bookId);
    if (tappedBook != null) {
      yield tappedBook;
    }
  }
});
