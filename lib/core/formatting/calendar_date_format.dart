abstract final class CalendarDateFormat {
  static const _monthAbbreviations = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String full(DateTime date) =>
      '${date.day} ${_monthAbbreviations[date.month - 1]} ${date.year}';
}
