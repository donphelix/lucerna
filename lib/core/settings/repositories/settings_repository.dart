import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';

abstract interface class SettingsRepository {
  Future<ReaderSettings> readerSettings();

  Future<void> saveReaderSettings(ReaderSettings settings);

  Future<ReaderSettings?> bookReaderSettings(String bookId);

  Future<void> saveBookReaderSettings(String bookId, ReaderSettings settings);

  Future<void> clearBookReaderSettings(String bookId);

  Future<int> dailyGoalMinutes();

  Future<void> saveDailyGoalMinutes(int minutes);

  Future<ReminderSettings> reminderSettings();

  Future<void> saveReminderSettings(ReminderSettings settings);

  Future<ThemeTimes> themeTimes();

  Future<void> saveThemeTimes(ThemeTimes times);
}
