import 'package:lucerna/core/settings/reader_settings.dart';

abstract interface class SettingsRepository {
  Future<ReaderSettings> readerSettings();

  Future<void> saveReaderSettings(ReaderSettings settings);

  Future<ReaderSettings?> bookReaderSettings(String bookId);

  Future<void> saveBookReaderSettings(String bookId, ReaderSettings settings);

  Future<void> clearBookReaderSettings(String bookId);

  Future<int> dailyGoalMinutes();

  Future<void> saveDailyGoalMinutes(int minutes);
}
