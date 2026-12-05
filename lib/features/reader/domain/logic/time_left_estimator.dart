import 'dart:math';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/reader/domain/models/reading_pace.dart';
import 'package:lucerna/features/reader/domain/models/time_left.dart';

class TimeLeftEstimator {
  const TimeLeftEstimator({required this.pace, required this.dailyGoalMinutes});

  static const roundingMinutes = 5;
  static const _wholeBook = 1.0;
  static const _shortestDailyGoalMinutes = 1;

  final ReadingPace pace;
  final int dailyGoalMinutes;

  TimeLeft? timeLeftAt(double bookProgress) {
    if (bookProgress >= Book.endOfBookProgress) {
      return null;
    }
    final secondsToRead = pace.timeToRead(_wholeBook - bookProgress).inSeconds;
    return TimeLeft(
      minutes: _roundedUpToWholeSteps(max(secondsToRead, 1)),
      dailyGoalMinutes: max(dailyGoalMinutes, _shortestDailyGoalMinutes),
    );
  }

  static int _roundedUpToWholeSteps(int seconds) =>
      (seconds / (roundingMinutes * Duration.secondsPerMinute)).ceil() *
      roundingMinutes;
}
