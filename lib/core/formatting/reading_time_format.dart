abstract final class ReadingTimeFormat {
  static const _minutesPerHour = 60;

  static String full(int minutes) {
    final hours = minutes ~/ _minutesPerHour;
    final minutesPastHour = minutes % _minutesPerHour;
    if (hours == 0) {
      return '$minutesPastHour min';
    }
    if (minutesPastHour == 0) {
      return '$hours h';
    }
    return '$hours h $minutesPastHour min';
  }

  static String compact(int minutes) {
    final hours = minutes ~/ _minutesPerHour;
    final minutesPastHour = minutes % _minutesPerHour;
    if (hours == 0) {
      return '${minutesPastHour}m';
    }
    if (minutesPastHour == 0) {
      return '${hours}h';
    }
    return '${hours}h${minutesPastHour.toString().padLeft(2, '0')}';
  }
}
