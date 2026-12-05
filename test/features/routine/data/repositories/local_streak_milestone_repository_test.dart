import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/features/routine/data/repositories/local_streak_milestone_repository.dart';
import 'package:lucerna/features/routine/domain/models/streak_milestone.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late LocalStreakMilestoneRepository repository;

  setUp(() async {
    database = await AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath);
    repository = LocalStreakMilestoneRepository(database);
  });

  tearDown(() => database.close());

  test('keeps milestones newest first, unseen until marked', () async {
    await repository.addAll([
      StreakMilestone(days: 3, reachedOn: DateTime(2026, 11, 28)),
      StreakMilestone(days: 7, reachedOn: DateTime(2026, 12, 2)),
    ]);

    final milestones = await repository.allNewestFirst();
    expect([for (final milestone in milestones) milestone.days], [7, 3]);
    expect(milestones.first.reachedOn, DateTime(2026, 12, 2));
    expect(milestones.every((milestone) => !milestone.isSeen), isTrue);

    await repository.markAllSeen();

    expect(
      (await repository.allNewestFirst()).every(
        (milestone) => milestone.isSeen,
      ),
      isTrue,
    );
  });
}
