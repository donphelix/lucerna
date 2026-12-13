class ReminderSettings {
  const ReminderSettings({
    this.isEnabled = false,
    this.minutesAfterMidnight = defaultMinutesAfterMidnight,
    this.remindsAgain = true,
  });

  factory ReminderSettings.fromJson(Map<String, Object?> json) =>
      ReminderSettings(
        isEnabled: json[_isEnabledKey] as bool? ?? false,
        minutesAfterMidnight:
            json[_minutesAfterMidnightKey] as int? ??
            defaultMinutesAfterMidnight,
        remindsAgain: json[_remindsAgainKey] as bool? ?? true,
      );

  static const defaultMinutesAfterMidnight = 19 * Duration.minutesPerHour;

  static const _isEnabledKey = 'isEnabled';
  static const _minutesAfterMidnightKey = 'minutesAfterMidnight';
  static const _remindsAgainKey = 'remindsAgain';

  final bool isEnabled;
  final int minutesAfterMidnight;
  final bool remindsAgain;

  int get hour => minutesAfterMidnight ~/ Duration.minutesPerHour;

  int get minute => minutesAfterMidnight % Duration.minutesPerHour;

  ReminderSettings copyWith({
    bool? isEnabled,
    int? minutesAfterMidnight,
    bool? remindsAgain,
  }) => ReminderSettings(
    isEnabled: isEnabled ?? this.isEnabled,
    minutesAfterMidnight: minutesAfterMidnight ?? this.minutesAfterMidnight,
    remindsAgain: remindsAgain ?? this.remindsAgain,
  );

  Map<String, Object?> toJson() => {
    _isEnabledKey: isEnabled,
    _minutesAfterMidnightKey: minutesAfterMidnight,
    _remindsAgainKey: remindsAgain,
  };

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.isEnabled == isEnabled &&
      other.minutesAfterMidnight == minutesAfterMidnight &&
      other.remindsAgain == remindsAgain;

  @override
  int get hashCode =>
      Object.hash(isEnabled, minutesAfterMidnight, remindsAgain);
}
