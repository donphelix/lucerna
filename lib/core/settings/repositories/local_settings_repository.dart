import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';
import 'package:lucerna/core/settings/repositories/settings_repository.dart';

class LocalSettingsRepository implements SettingsRepository {
  const LocalSettingsRepository(this._database);

  static const defaultDailyGoalMinutes = 60;

  static const _settingsTable = 'settings';
  static const _keyColumn = 'key';
  static const _valueColumn = 'value';
  static const _readerSettingsKey = 'reader_settings';
  static const _dailyGoalMinutesKey = 'daily_goal_minutes';
  static const _bookReaderSettingsKeyPrefix = 'reader_settings/';
  static const _reminderSettingsKey = 'reminder_settings';
  static const _themeTimesKey = 'theme_times';

  final Database _database;

  @override
  Future<ReaderSettings> readerSettings() async {
    final storedJson = await _read(_readerSettingsKey);
    if (storedJson == null) {
      return const ReaderSettings();
    }
    return ReaderSettings.fromJson(
      jsonDecode(storedJson) as Map<String, Object?>,
    );
  }

  @override
  Future<void> saveReaderSettings(ReaderSettings settings) =>
      _write(_readerSettingsKey, jsonEncode(settings.toJson()));

  @override
  Future<ReaderSettings?> bookReaderSettings(String bookId) async {
    final storedJson = await _read(_bookReaderSettingsKey(bookId));
    if (storedJson == null) {
      return null;
    }
    return ReaderSettings.fromJson(
      jsonDecode(storedJson) as Map<String, Object?>,
    );
  }

  @override
  Future<void> saveBookReaderSettings(String bookId, ReaderSettings settings) =>
      _write(_bookReaderSettingsKey(bookId), jsonEncode(settings.toJson()));

  @override
  Future<void> clearBookReaderSettings(String bookId) => _database.delete(
    _settingsTable,
    where: '$_keyColumn = ?',
    whereArgs: [_bookReaderSettingsKey(bookId)],
  );

  static String _bookReaderSettingsKey(String bookId) =>
      '$_bookReaderSettingsKeyPrefix$bookId';

  @override
  Future<int> dailyGoalMinutes() async =>
      int.tryParse(await _read(_dailyGoalMinutesKey) ?? '') ??
      defaultDailyGoalMinutes;

  @override
  Future<void> saveDailyGoalMinutes(int minutes) =>
      _write(_dailyGoalMinutesKey, '$minutes');

  @override
  Future<ReminderSettings> reminderSettings() async {
    final storedJson = await _read(_reminderSettingsKey);
    if (storedJson == null) {
      return const ReminderSettings();
    }
    return ReminderSettings.fromJson(
      jsonDecode(storedJson) as Map<String, Object?>,
    );
  }

  @override
  Future<void> saveReminderSettings(ReminderSettings settings) =>
      _write(_reminderSettingsKey, jsonEncode(settings.toJson()));

  @override
  Future<ThemeTimes> themeTimes() async {
    final storedJson = await _read(_themeTimesKey);
    if (storedJson == null) {
      return const ThemeTimes();
    }
    return ThemeTimes.fromJson(jsonDecode(storedJson) as Map<String, Object?>);
  }

  @override
  Future<void> saveThemeTimes(ThemeTimes times) =>
      _write(_themeTimesKey, jsonEncode(times.toJson()));

  Future<String?> _read(String key) async {
    final rows = await _database.query(
      _settingsTable,
      where: '$_keyColumn = ?',
      whereArgs: [key],
    );
    return rows.isEmpty ? null : rows.single[_valueColumn] as String;
  }

  Future<void> _write(String key, String value) => _database.insert(
    _settingsTable,
    {_keyColumn: key, _valueColumn: value},
    conflictAlgorithm: ConflictAlgorithm.replace,
  );
}
