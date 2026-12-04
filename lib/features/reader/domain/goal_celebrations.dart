import 'package:lucerna/features/reader/domain/goal_reached.dart';

abstract interface class GoalCelebrations {
  Stream<GoalReached> get goalsReached;
}
