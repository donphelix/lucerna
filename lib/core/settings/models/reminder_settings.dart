class ReminderSettings {
  const ReminderSettings({
    this.isEnabled = false,
    this.minutesAfterMidnight = defaultMinutesAfterMidnight,
    this.remindsAgain = true,
    this.remindsFromMorning = true,
    this.morningMinutesAfterMidnight = defaultMorningMinutesAfterMidnight,
  });

  factory ReminderSettings.fromJson(Map<String, Object?> json) =>
      ReminderSettings(
        isEnabled: json[_isEnabledKey] as bool? ?? false,
        minutesAfterMidnight:
            json[_minutesAfterMidnightKey] as int? ??
            defaultMinutesAfterMidnight,
        remindsAgain: json[_remindsAgainKey] as bool? ?? true,
        remindsFromMorning: json[_remindsFromMorningKey] as bool? ?? true,
        morningMinutesAfterMidnight:
            json[_morningMinutesAfterMidnightKey] as int? ??
            defaultMorningMinutesAfterMidnight,
      );

  static const defaultMinutesAfterMidnight = 19 * Duration.minutesPerHour;
  static const defaultMorningMinutesAfterMidnight = 7 * Duration.minutesPerHour;

  static const _isEnabledKey = 'isEnabled';
  static const _minutesAfterMidnightKey = 'minutesAfterMidnight';
  static const _remindsAgainKey = 'remindsAgain';
  static const _remindsFromMorningKey = 'remindsFromMorning';
  static const _morningMinutesAfterMidnightKey = 'morningMinutesAfterMidnight';

  final bool isEnabled;
  final int minutesAfterMidnight;
  final bool remindsAgain;
  final bool remindsFromMorning;
  final int morningMinutesAfterMidnight;

  int get hour => minutesAfterMidnight ~/ Duration.minutesPerHour;

  int get minute => minutesAfterMidnight % Duration.minutesPerHour;

  int get morningHour => morningMinutesAfterMidnight ~/ Duration.minutesPerHour;

  int get morningMinute =>
      morningMinutesAfterMidnight % Duration.minutesPerHour;

  ReminderSettings copyWith({
    bool? isEnabled,
    int? minutesAfterMidnight,
    bool? remindsAgain,
    bool? remindsFromMorning,
    int? morningMinutesAfterMidnight,
  }) => ReminderSettings(
    isEnabled: isEnabled ?? this.isEnabled,
    minutesAfterMidnight: minutesAfterMidnight ?? this.minutesAfterMidnight,
    remindsAgain: remindsAgain ?? this.remindsAgain,
    remindsFromMorning: remindsFromMorning ?? this.remindsFromMorning,
    morningMinutesAfterMidnight:
        morningMinutesAfterMidnight ?? this.morningMinutesAfterMidnight,
  );

  Map<String, Object?> toJson() => {
    _isEnabledKey: isEnabled,
    _minutesAfterMidnightKey: minutesAfterMidnight,
    _remindsAgainKey: remindsAgain,
    _remindsFromMorningKey: remindsFromMorning,
    _morningMinutesAfterMidnightKey: morningMinutesAfterMidnight,
  };

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.isEnabled == isEnabled &&
      other.minutesAfterMidnight == minutesAfterMidnight &&
      other.remindsAgain == remindsAgain &&
      other.remindsFromMorning == remindsFromMorning &&
      other.morningMinutesAfterMidnight == morningMinutesAfterMidnight;

  @override
  int get hashCode => Object.hash(
    isEnabled,
    minutesAfterMidnight,
    remindsAgain,
    remindsFromMorning,
    morningMinutesAfterMidnight,
  );
}
