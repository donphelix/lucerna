import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/settings/logic/reader_theme_schedule.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/reader_theme_choice.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';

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

  test('follows the times you set, to the minute', () {
    const earlyRiserSchedule = ReaderThemeSchedule(
      ThemeTimes(dayStartsAt: 5 * 60 + 30, eveningStartsAt: 17 * 60),
    );

    expect(earlyRiserSchedule.themeAt(todayAt(5, 29)), ReaderTheme.night);
    expect(earlyRiserSchedule.themeAt(todayAt(5, 30)), ReaderTheme.day);
    expect(earlyRiserSchedule.themeAt(todayAt(17)), ReaderTheme.evening);
    expect(earlyRiserSchedule.nextChangeAfter(todayAt(3)), todayAt(5, 30));
    expect(
      earlyRiserSchedule.nextChangeAfter(todayAt(22)),
      DateTime(2026, 12, 1, 5, 30),
    );
  });

  test('keeps the evening theme until a night that starts after midnight', () {
    const lateNightSchedule = ReaderThemeSchedule(
      ThemeTimes(nightStartsAt: 30),
    );

    expect(lateNightSchedule.themeAt(todayAt(23, 59)), ReaderTheme.evening);
    expect(lateNightSchedule.themeAt(todayAt(0, 30)), ReaderTheme.night);
    expect(lateNightSchedule.nextChangeAfter(todayAt(0, 10)), todayAt(0, 30));
  });
}
