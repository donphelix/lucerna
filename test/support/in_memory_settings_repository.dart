import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';
import 'package:lucerna/core/settings/repositories/settings_repository.dart';

class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository({
    this.storedReaderSettings = const ReaderSettings(),
    this.storedDailyGoalMinutes = 15,
    this.storedReminderSettings = const ReminderSettings(),
    this.storedThemeTimes = const ThemeTimes(),
  });

  ReaderSettings storedReaderSettings;
  final storedBookReaderSettings = <String, ReaderSettings>{};
  int storedDailyGoalMinutes;
  ReminderSettings storedReminderSettings;
  ThemeTimes storedThemeTimes;

  @override
  Future<ReaderSettings> readerSettings() async => storedReaderSettings;

  @override
  Future<void> saveReaderSettings(ReaderSettings settings) async =>
      storedReaderSettings = settings;

  @override
  Future<ReaderSettings?> bookReaderSettings(String bookId) async =>
      storedBookReaderSettings[bookId];

  @override
  Future<void> saveBookReaderSettings(
    String bookId,
    ReaderSettings settings,
  ) async => storedBookReaderSettings[bookId] = settings;

  @override
  Future<void> clearBookReaderSettings(String bookId) async =>
      storedBookReaderSettings.remove(bookId);

  @override
  Future<int> dailyGoalMinutes() async => storedDailyGoalMinutes;

  @override
  Future<void> saveDailyGoalMinutes(int minutes) async =>
      storedDailyGoalMinutes = minutes;

  @override
  Future<ReminderSettings> reminderSettings() async => storedReminderSettings;

  @override
  Future<void> saveReminderSettings(ReminderSettings settings) async =>
      storedReminderSettings = settings;

  @override
  Future<ThemeTimes> themeTimes() async => storedThemeTimes;

  @override
  Future<void> saveThemeTimes(ThemeTimes times) async =>
      storedThemeTimes = times;
}
