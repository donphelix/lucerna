import 'package:lucerna/features/reader/domain/goal_celebrations.dart';
import 'package:lucerna/features/reader/domain/goal_reached.dart';

class NoGoalCelebrations implements GoalCelebrations {
  const NoGoalCelebrations();

  @override
  Stream<GoalReached> get goalsReached => const Stream.empty();
}
