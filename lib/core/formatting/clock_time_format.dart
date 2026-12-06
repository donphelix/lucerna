import 'package:material_ui/material_ui.dart';

abstract final class ClockTimeFormat {
  static TimeOfDay timeOfDayOf(int minutesAfterMidnight) => TimeOfDay(
    hour: minutesAfterMidnight ~/ TimeOfDay.minutesPerHour,
    minute: minutesAfterMidnight % TimeOfDay.minutesPerHour,
  );

  static int minutesAfterMidnightOf(TimeOfDay time) =>
      time.hour * TimeOfDay.minutesPerHour + time.minute;

  static String of(BuildContext context, int minutesAfterMidnight) =>
      timeOfDayOf(minutesAfterMidnight).format(context);
}
