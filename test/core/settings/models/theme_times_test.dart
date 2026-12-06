import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';

void main() {
  const fiveInTheMorning = 5 * 60;

  test('starts at seven, six in the evening and nine at night', () {
    const themeTimes = ThemeTimes();

    expect(themeTimes.startOf(ReaderTheme.day), 7 * 60);
    expect(themeTimes.startOf(ReaderTheme.evening), 18 * 60);
    expect(themeTimes.startOf(ReaderTheme.night), 21 * 60);
    expect(themeTimes.isDefault, isTrue);
  });

  test('changes the start of one theme only', () {
    final themeTimes = const ThemeTimes().withStart(
      ReaderTheme.day,
      fiveInTheMorning,
    );

    expect(themeTimes.dayStartsAt, fiveInTheMorning);
    expect(themeTimes.eveningStartsAt, ThemeTimes.defaultEveningStartsAt);
    expect(themeTimes.isDefault, isFalse);
  });

  test('lists the themes in the order they start in the day', () {
    const themeTimes = ThemeTimes(nightStartsAt: 30);

    expect(themeTimes.themesInDayOrder, [
      ReaderTheme.night,
      ReaderTheme.day,
      ReaderTheme.evening,
    ]);
  });

  test('never schedules the midnight theme', () {
    expect(
      () => const ThemeTimes().startOf(ReaderTheme.midnight),
      throwsArgumentError,
    );
  });

  test('is saved and read back', () {
    const themeTimes = ThemeTimes(dayStartsAt: fiveInTheMorning);

    expect(ThemeTimes.fromJson(themeTimes.toJson()), themeTimes);
  });

  test('uses the default for a time never saved', () {
    expect(
      ThemeTimes.fromJson(const {'dayStartsAt': fiveInTheMorning}),
      const ThemeTimes(dayStartsAt: fiveInTheMorning),
    );
  });
}
