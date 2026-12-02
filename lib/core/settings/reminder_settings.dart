class ReminderSettings {
  const ReminderSettings({
    this.isEnabled = false,
    this.minutesAfterMidnight = defaultMinutesAfterMidnight,
  });

  factory ReminderSettings.fromJson(Map<String, Object?> json) =>
      ReminderSettings(
        isEnabled: json[_isEnabledKey] as bool? ?? false,
        minutesAfterMidnight:
            json[_minutesAfterMidnightKey] as int? ??
            defaultMinutesAfterMidnight,
      );

  static const defaultMinutesAfterMidnight = 19 * Duration.minutesPerHour;

  static const _isEnabledKey = 'isEnabled';
  static const _minutesAfterMidnightKey = 'minutesAfterMidnight';

  final bool isEnabled;
  final int minutesAfterMidnight;

  int get hour => minutesAfterMidnight ~/ Duration.minutesPerHour;

  int get minute => minutesAfterMidnight % Duration.minutesPerHour;

  ReminderSettings copyWith({bool? isEnabled, int? minutesAfterMidnight}) =>
      ReminderSettings(
        isEnabled: isEnabled ?? this.isEnabled,
        minutesAfterMidnight: minutesAfterMidnight ?? this.minutesAfterMidnight,
      );

  Map<String, Object?> toJson() => {
    _isEnabledKey: isEnabled,
    _minutesAfterMidnightKey: minutesAfterMidnight,
  };

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.isEnabled == isEnabled &&
      other.minutesAfterMidnight == minutesAfterMidnight;

  @override
  int get hashCode => Object.hash(isEnabled, minutesAfterMidnight);
}
