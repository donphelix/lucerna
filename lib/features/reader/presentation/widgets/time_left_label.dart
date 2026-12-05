import 'package:lucerna/core/formatting/reading_time_format.dart';
import 'package:lucerna/features/reader/domain/models/time_left.dart';

abstract final class TimeLeftLabel {
  static String of(TimeLeft timeLeft) =>
      'About ${ReadingTimeFormat.full(timeLeft.minutes)} left · '
      '${_daysAtGoal(timeLeft.daysAtGoal)} at your goal';

  static String _daysAtGoal(int days) => days == 1 ? '1 day' : '$days days';
}
