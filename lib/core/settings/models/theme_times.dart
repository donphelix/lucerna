import 'package:lucerna/core/settings/models/reader_theme.dart';

class ThemeTimes {
  const ThemeTimes({
    this.dayStartsAt = defaultDayStartsAt,
    this.eveningStartsAt = defaultEveningStartsAt,
    this.nightStartsAt = defaultNightStartsAt,
  });

  factory ThemeTimes.fromJson(Map<String, Object?> json) => ThemeTimes(
    dayStartsAt: json[_dayStartsAtKey] as int? ?? defaultDayStartsAt,
    eveningStartsAt:
        json[_eveningStartsAtKey] as int? ?? defaultEveningStartsAt,
    nightStartsAt: json[_nightStartsAtKey] as int? ?? defaultNightStartsAt,
  );

  static const defaultDayStartsAt = 7 * Duration.minutesPerHour;
  static const defaultEveningStartsAt = 18 * Duration.minutesPerHour;
  static const defaultNightStartsAt = 21 * Duration.minutesPerHour;
  static const scheduledThemes = [
    ReaderTheme.day,
    ReaderTheme.evening,
    ReaderTheme.night,
  ];

  static const _dayStartsAtKey = 'dayStartsAt';
  static const _eveningStartsAtKey = 'eveningStartsAt';
  static const _nightStartsAtKey = 'nightStartsAt';

  final int dayStartsAt;
  final int eveningStartsAt;
  final int nightStartsAt;

  bool get isDefault => this == const ThemeTimes();

  int startOf(ReaderTheme theme) => switch (theme) {
    ReaderTheme.day => dayStartsAt,
    ReaderTheme.evening => eveningStartsAt,
    ReaderTheme.night => nightStartsAt,
    ReaderTheme.midnight => throw _notScheduled(theme),
  };

  List<ReaderTheme> get themesInDayOrder =>
      [...scheduledThemes]
        ..sort((first, second) => startOf(first).compareTo(startOf(second)));

  ThemeTimes withStart(ReaderTheme theme, int minutesAfterMidnight) =>
      switch (theme) {
        ReaderTheme.day => copyWith(dayStartsAt: minutesAfterMidnight),
        ReaderTheme.evening => copyWith(eveningStartsAt: minutesAfterMidnight),
        ReaderTheme.night => copyWith(nightStartsAt: minutesAfterMidnight),
        ReaderTheme.midnight => throw _notScheduled(theme),
      };

  static ArgumentError _notScheduled(ReaderTheme theme) => ArgumentError.value(
    theme,
    'theme',
    'is only chosen by hand, never by the time of day',
  );

  ThemeTimes copyWith({
    int? dayStartsAt,
    int? eveningStartsAt,
    int? nightStartsAt,
  }) => ThemeTimes(
    dayStartsAt: dayStartsAt ?? this.dayStartsAt,
    eveningStartsAt: eveningStartsAt ?? this.eveningStartsAt,
    nightStartsAt: nightStartsAt ?? this.nightStartsAt,
  );

  Map<String, Object?> toJson() => {
    _dayStartsAtKey: dayStartsAt,
    _eveningStartsAtKey: eveningStartsAt,
    _nightStartsAtKey: nightStartsAt,
  };

  @override
  bool operator ==(Object other) =>
      other is ThemeTimes &&
      other.dayStartsAt == dayStartsAt &&
      other.eveningStartsAt == eveningStartsAt &&
      other.nightStartsAt == nightStartsAt;

  @override
  int get hashCode => Object.hash(dayStartsAt, eveningStartsAt, nightStartsAt);
}
