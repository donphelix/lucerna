import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/reader_theme_choice.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';

class ReaderThemeSchedule {
  const ReaderThemeSchedule([this._times = const ThemeTimes()]);

  static const _minutesInDay = Duration.minutesPerDay;

  final ThemeTimes _times;

  ReaderTheme themeFor(ReaderThemeChoice choice, DateTime time) =>
      choice.fixedTheme ?? themeAt(time);

  ReaderTheme themeAt(DateTime time) {
    final int minuteOfDay = _minuteOfDay(time);
    final List<ReaderTheme> themesStartedToday = _times.themesInDayOrder
        .where((theme) => _times.startOf(theme) <= minuteOfDay)
        .toList();
    if (themesStartedToday.isEmpty) {
      return _times.themesInDayOrder.last;
    }

    return themesStartedToday.last;
  }

  DateTime nextChangeAfter(DateTime time) {
    final int minuteOfDay = _minuteOfDay(time);
    final List<int> startsInDayOrder = _times.themesInDayOrder
        .map(_times.startOf)
        .toList();
    final int nextStart = startsInDayOrder.firstWhere(
      (start) => start > minuteOfDay,
      orElse: () => startsInDayOrder.first + _minutesInDay,
    );

    return DateTime(time.year, time.month, time.day, 0, nextStart);
  }

  static int _minuteOfDay(DateTime time) =>
      time.hour * Duration.minutesPerHour + time.minute;
}
