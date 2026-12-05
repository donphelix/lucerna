import 'package:lucerna/features/routine/domain/interfaces/streak_milestone_repository.dart';
import 'package:lucerna/features/routine/domain/models/streak_milestone.dart';

class InMemoryStreakMilestoneRepository implements StreakMilestoneRepository {
  InMemoryStreakMilestoneRepository([
    List<StreakMilestone> milestones = const [],
  ]) : _milestones = [...milestones];

  final List<StreakMilestone> _milestones;

  @override
  Future<List<StreakMilestone>> allNewestFirst() async =>
      [..._milestones]..sort(
        (first, second) => second.reachedOn.compareTo(first.reachedOn) != 0
            ? second.reachedOn.compareTo(first.reachedOn)
            : second.days.compareTo(first.days),
      );

  @override
  Future<void> addAll(List<StreakMilestone> milestones) async =>
      _milestones.addAll(milestones);

  @override
  Future<void> markAllSeen() async {
    final seenMilestones = [
      for (final milestone in _milestones)
        StreakMilestone(
          days: milestone.days,
          reachedOn: milestone.reachedOn,
          isSeen: true,
        ),
    ];
    _milestones
      ..clear()
      ..addAll(seenMilestones);
  }
}
