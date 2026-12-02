import 'package:lucerna/features/reminder/domain/reminder.dart';

abstract interface class ReminderScheduler {
  Future<bool> requestPermission();

  Future<void> replaceScheduledReminders(List<Reminder> reminders);
}
