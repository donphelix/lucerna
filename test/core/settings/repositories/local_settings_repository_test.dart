import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme_choice.dart';
import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';
import 'package:lucerna/core/settings/repositories/local_settings_repository.dart';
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

    expect(readerSettings.themeChoice, ReaderSettings.defaultThemeChoice);
    expect(readerSettings.fontScale, ReaderSettings.defaultFontScale);
    expect(
      await repository.dailyGoalMinutes(),
      LocalSettingsRepository.defaultDailyGoalMinutes,
    );
  });

  test('remembers the latest reader settings', () async {
    await repository.saveReaderSettings(
      const ReaderSettings(themeChoice: ReaderThemeChoice.evening),
    );
    await repository.saveReaderSettings(
      const ReaderSettings(
        themeChoice: ReaderThemeChoice.night,
        fontScale: 1.6,
      ),
    );

    final readerSettings = await repository.readerSettings();

    expect(readerSettings.themeChoice, ReaderThemeChoice.night);
    expect(readerSettings.fontScale, 1.6);
  });

  test('starts with the reminder off at seven in the evening', () async {
    final reminderSettings = await repository.reminderSettings();

    expect(reminderSettings.isEnabled, isFalse);
    expect((reminderSettings.hour, reminderSettings.minute), (19, 0));
    expect(reminderSettings.remindsAgain, isTrue);
    expect(reminderSettings.remindsFromMorning, isTrue);
    expect(
      (reminderSettings.morningHour, reminderSettings.morningMinute),
      (7, 0),
    );
  });

  test('remembers the reminder', () async {
    const settings = ReminderSettings(
      isEnabled: true,
      minutesAfterMidnight: 20 * 60 + 30,
      remindsAgain: false,
      remindsFromMorning: false,
      morningMinutesAfterMidnight: 6 * 60 + 15,
    );

    await repository.saveReminderSettings(settings);

    expect(await repository.reminderSettings(), settings);
  });

  test('starts with the default theme times', () async {
    expect(await repository.themeTimes(), const ThemeTimes());
  });

  test('remembers the theme times', () async {
    const themeTimes = ThemeTimes(
      dayStartsAt: 5 * 60,
      eveningStartsAt: 17 * 60,
    );

    await repository.saveThemeTimes(themeTimes);

    expect(await repository.themeTimes(), themeTimes);
  });

  test('remembers the daily goal', () async {
    await repository.saveDailyGoalMinutes(30);

    expect(await repository.dailyGoalMinutes(), 30);
  });

  test('keeps each book\'s display settings apart from the defaults', () async {
    const waldenSettings = ReaderSettings(fontScale: 1.6);
    await repository.saveReaderSettings(const ReaderSettings(fontScale: 1.1));
    await repository.saveBookReaderSettings('walden', waldenSettings);

    expect(await repository.bookReaderSettings('walden'), waldenSettings);
    expect(await repository.bookReaderSettings('emma'), isNull);
    expect(
      await repository.readerSettings(),
      const ReaderSettings(fontScale: 1.1),
    );

    await repository.clearBookReaderSettings('walden');

    expect(await repository.bookReaderSettings('walden'), isNull);
  });
}
