import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/reader_theme_choice.dart';

class ReaderThemeSchedule {
  const ReaderThemeSchedule();

  static const dayStartHour = 7;
  static const eveningStartHour = 18;
  static const nightStartHour = 21;
  static const _hoursInDay = 24;

  static const _themeStarts = [
    (hour: dayStartHour, theme: ReaderTheme.day),
    (hour: eveningStartHour, theme: ReaderTheme.evening),
    (hour: nightStartHour, theme: ReaderTheme.night),
  ];

  ReaderTheme themeFor(ReaderThemeChoice choice, DateTime time) =>
      choice.fixedTheme ?? themeAt(time);

  ReaderTheme themeAt(DateTime time) => _themeStarts
      .lastWhere(
        (themeStart) => themeStart.hour <= time.hour,
        orElse: () => _themeStarts.last,
      )
      .theme;

  DateTime nextChangeAfter(DateTime time) {
    final upcomingStartHour = _themeStarts
        .map((themeStart) => themeStart.hour)
        .firstWhere(
          (startHour) => startHour > time.hour,
          orElse: () => _themeStarts.first.hour + _hoursInDay,
        );
    return DateTime(time.year, time.month, time.day, upcomingStartHour);
  }
}
