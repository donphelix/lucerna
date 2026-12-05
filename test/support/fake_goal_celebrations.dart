import 'dart:async';

import 'package:lucerna/features/reader/domain/interfaces/goal_celebrations.dart';
import 'package:lucerna/features/reader/domain/models/goal_reached.dart';

class FakeGoalCelebrations implements GoalCelebrations {
  final _goalsReached = StreamController<GoalReached>.broadcast();

  void reach(GoalReached goalReached) => _goalsReached.add(goalReached);

  @override
  Stream<GoalReached> get goalsReached => _goalsReached.stream;
}
