import 'package:lucerna/features/routine/domain/models/streak_milestone.dart';

abstract interface class StreakMilestoneRepository {
  Future<List<StreakMilestone>> allNewestFirst();

  Future<void> addAll(List<StreakMilestone> milestones);

  Future<void> markAllSeen();
}
