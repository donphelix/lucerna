import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/settings/logic/reader_theme_schedule.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/reader_theme_choice.dart';

void main() {
  const schedule = ReaderThemeSchedule();

  DateTime todayAt(int hour, [int minute = 0]) =>
      DateTime(2026, 11, 30, hour, minute);

  test('picks the theme for each part of the day', () {
    expect(schedule.themeAt(todayAt(6, 59)), ReaderTheme.night);
    expect(schedule.themeAt(todayAt(7)), ReaderTheme.day);
    expect(schedule.themeAt(todayAt(17, 59)), ReaderTheme.day);
    expect(schedule.themeAt(todayAt(18)), ReaderTheme.evening);
    expect(schedule.themeAt(todayAt(21)), ReaderTheme.night);
    expect(schedule.themeAt(todayAt(0)), ReaderTheme.night);
  });

  test('knows when the theme changes next', () {
    expect(schedule.nextChangeAfter(todayAt(3)), todayAt(7));
    expect(schedule.nextChangeAfter(todayAt(7)), todayAt(18));
    expect(schedule.nextChangeAfter(todayAt(19, 30)), todayAt(21));
    expect(schedule.nextChangeAfter(todayAt(22)), DateTime(2026, 12, 1, 7));
  });

  test('keeps a chosen theme whatever the time', () {
    expect(
      schedule.themeFor(ReaderThemeChoice.midnight, todayAt(12)),
      ReaderTheme.midnight,
    );
    expect(
      schedule.themeFor(ReaderThemeChoice.automatic, todayAt(12)),
      ReaderTheme.day,
    );
  });
}
