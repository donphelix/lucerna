import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/features/routine/data/repositories/local_session_repository.dart';
import 'package:lucerna/features/routine/domain/models/reading_session.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late LocalSessionRepository repository;

  setUp(() async {
    database = await AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath);
    repository = LocalSessionRepository(database);
  });

  tearDown(() => database.close());

  Future<void> addSession(
    DateTime startedAt,
    Duration duration, {
    double startProgress = 0.1,
    double endProgress = 0.2,
  }) => repository.add(
    ReadingSession(
      bookId: 'walden',
      startedAt: startedAt,
      endedAt: startedAt.add(duration),
      startProgress: startProgress,
      endProgress: endProgress,
    ),
  );

  test('adds up whole minutes per day', () async {
    await addSession(
      DateTime(2026, 11, 28, 8),
      const Duration(minutes: 10, seconds: 40),
    );
    await addSession(
      DateTime(2026, 11, 28, 21),
      const Duration(minutes: 4, seconds: 30),
    );
    await addSession(DateTime(2026, 11, 29, 8), const Duration(minutes: 20));

    final minutesByDay = await repository.minutesByDay(
      since: DateTime(2026, 11, 1),
    );

    expect(minutesByDay, {
      DateTime(2026, 11, 28): 15,
      DateTime(2026, 11, 29): 20,
    });
  });

  test('splits reading across midnight between the two days', () async {
    await addSession(
      DateTime(2026, 11, 29, 23, 50),
      const Duration(minutes: 25),
    );

    final minutesByDay = await repository.minutesByDay(
      since: DateTime(2026, 11, 1),
    );

    expect(minutesByDay, {
      DateTime(2026, 11, 29): 10,
      DateTime(2026, 11, 30): 15,
    });
  });

  test('adds up the progress gained since a moment', () async {
    await addSession(
      DateTime(2026, 11, 29, 21),
      const Duration(minutes: 30),
      startProgress: 0.1,
      endProgress: 0.3,
    );
    await addSession(
      DateTime(2026, 11, 30, 8),
      const Duration(minutes: 30),
      startProgress: 0.30,
      endProgress: 0.35,
    );
    await addSession(
      DateTime(2026, 11, 30, 19),
      const Duration(minutes: 30),
      startProgress: 0.40,
      endProgress: 0.47,
    );

    expect(
      await repository.progressGainedSince(DateTime(2026, 11, 30)),
      closeTo(0.12, 1e-9),
    );
  });

  test(
    'gains no progress from sessions saved before progress was kept',
    () async {
      await database.insert('sessions', {
        'book_id': 'walden',
        'started_at': DateTime(2026, 11, 30, 8).millisecondsSinceEpoch,
        'ended_at': DateTime(2026, 11, 30, 9).millisecondsSinceEpoch,
      });

      expect(await repository.progressGainedSince(DateTime(2026, 11, 30)), 0);
      expect(await repository.minutesByDay(since: DateTime(2026, 11, 30)), {
        DateTime(2026, 11, 30): 60,
      });
    },
  );

  test('leaves out sessions from before the requested day', () async {
    await addSession(DateTime(2026, 10, 1, 8), const Duration(minutes: 30));
    await addSession(DateTime(2026, 11, 29, 8), const Duration(minutes: 5));

    final minutesByDay = await repository.minutesByDay(
      since: DateTime(2026, 11, 1),
    );

    expect(minutesByDay, {DateTime(2026, 11, 29): 5});
  });
}
