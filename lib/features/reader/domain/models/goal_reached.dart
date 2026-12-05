class GoalReached {
  const GoalReached({
    required this.minutesReadToday,
    required this.progressGainedToday,
    required this.streakDays,
  });

  final int minutesReadToday;
  final double progressGainedToday;
  final int streakDays;
}
