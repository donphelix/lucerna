class TimeLeft {
  const TimeLeft({required this.minutes, required this.dailyGoalMinutes});

  final int minutes;
  final int dailyGoalMinutes;

  int get daysAtGoal => (minutes / dailyGoalMinutes).ceil();
}
