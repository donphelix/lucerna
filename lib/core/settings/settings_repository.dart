import 'package:lucerna/core/settings/reader_settings.dart';

abstract interface class SettingsRepository {
  Future<ReaderSettings> readerSettings();

  Future<void> saveReaderSettings(ReaderSettings settings);

  Future<int> dailyGoalMinutes();

  Future<void> saveDailyGoalMinutes(int minutes);
}
