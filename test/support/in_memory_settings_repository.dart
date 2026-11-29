import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/core/settings/settings_repository.dart';

class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository({
    this.storedReaderSettings = const ReaderSettings(),
    this.storedDailyGoalMinutes = 15,
  });

  ReaderSettings storedReaderSettings;
  int storedDailyGoalMinutes;

  @override
  Future<ReaderSettings> readerSettings() async => storedReaderSettings;

  @override
  Future<void> saveReaderSettings(ReaderSettings settings) async =>
      storedReaderSettings = settings;

  @override
  Future<int> dailyGoalMinutes() async => storedDailyGoalMinutes;

  @override
  Future<void> saveDailyGoalMinutes(int minutes) async =>
      storedDailyGoalMinutes = minutes;
}
