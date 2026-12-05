import 'package:sqflite/sqflite.dart';

import 'package:lucerna/features/routine/domain/interfaces/streak_milestone_repository.dart';
import 'package:lucerna/features/routine/domain/models/streak_milestone.dart';

class LocalStreakMilestoneRepository implements StreakMilestoneRepository {
  const LocalStreakMilestoneRepository(this._database);

  static const _milestonesTable = 'streak_milestones';
  static const _daysColumn = 'days';
  static const _reachedOnColumn = 'reached_on';
  static const _isSeenColumn = 'is_seen';
  static const _yes = 1;
  static const _no = 0;

  final Database _database;

  @override
  Future<List<StreakMilestone>> allNewestFirst() async {
    final rows = await _database.query(
      _milestonesTable,
      orderBy: '$_reachedOnColumn DESC, $_daysColumn DESC',
    );
    return [
      for (final row in rows)
        StreakMilestone(
          days: row[_daysColumn]! as int,
          reachedOn: DateTime.fromMillisecondsSinceEpoch(
            row[_reachedOnColumn]! as int,
          ),
          isSeen: row[_isSeenColumn] == _yes,
        ),
    ];
  }

  @override
  Future<void> addAll(List<StreakMilestone> milestones) async {
    final batch = _database.batch();
    for (final milestone in milestones) {
      batch.insert(_milestonesTable, {
        _daysColumn: milestone.days,
        _reachedOnColumn: milestone.reachedOn.millisecondsSinceEpoch,
        _isSeenColumn: milestone.isSeen ? _yes : _no,
      });
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> markAllSeen() =>
      _database.update(_milestonesTable, {_isSeenColumn: _yes});
}
