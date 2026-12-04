class StreakMilestone {
  const StreakMilestone({
    required this.days,
    required this.reachedOn,
    this.isSeen = false,
  });

  static const milestoneDays = [3, 7, 30, 100, 365];

  final int days;
  final DateTime reachedOn;
  final bool isSeen;
}
