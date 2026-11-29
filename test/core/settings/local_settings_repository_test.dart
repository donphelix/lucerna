import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/core/settings/local_settings_repository.dart';
import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/core/settings/reader_theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late LocalSettingsRepository repository;

  setUp(() async {
    database = await AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath);
    repository = LocalSettingsRepository(database);
  });

  tearDown(() => database.close());

  test('starts with the default settings', () async {
    final readerSettings = await repository.readerSettings();

    expect(readerSettings.theme, ReaderSettings.defaultTheme);
    expect(readerSettings.fontScale, ReaderSettings.defaultFontScale);
    expect(
      await repository.dailyGoalMinutes(),
      LocalSettingsRepository.defaultDailyGoalMinutes,
    );
  });

  test('remembers the latest reader settings', () async {
    await repository.saveReaderSettings(
      const ReaderSettings(theme: ReaderTheme.sepia),
    );
    await repository.saveReaderSettings(
      const ReaderSettings(theme: ReaderTheme.dark, fontScale: 1.6),
    );

    final readerSettings = await repository.readerSettings();

    expect(readerSettings.theme, ReaderTheme.dark);
    expect(readerSettings.fontScale, 1.6);
  });

  test('remembers the daily goal', () async {
    await repository.saveDailyGoalMinutes(30);

    expect(await repository.dailyGoalMinutes(), 30);
  });
}
