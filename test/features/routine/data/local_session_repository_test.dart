import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/features/routine/data/local_session_repository.dart';
import 'package:lucerna/features/routine/domain/reading_session.dart';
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

  Future<void> addSession(DateTime startedAt, Duration duration) =>
      repository.add(
        ReadingSession(
          bookId: 'walden',
          startedAt: startedAt,
          endedAt: startedAt.add(duration),
        ),
      );

  test('adds up whole minutes per day the sessions started on', () async {
    await addSession(
      DateTime(2026, 11, 28, 8),
      const Duration(minutes: 10, seconds: 40),
    );
    await addSession(
      DateTime(2026, 11, 28, 21),
      const Duration(minutes: 4, seconds: 30),
    );
    await addSession(
      DateTime(2026, 11, 29, 23, 50),
      const Duration(minutes: 20),
    );

    final minutesByDay = await repository.minutesByDay(
      since: DateTime(2026, 11, 1),
    );

    expect(minutesByDay, {
      DateTime(2026, 11, 28): 15,
      DateTime(2026, 11, 29): 20,
    });
  });

  test('leaves out sessions from before the requested day', () async {
    await addSession(DateTime(2026, 10, 1, 8), const Duration(minutes: 30));
    await addSession(DateTime(2026, 11, 29, 8), const Duration(minutes: 5));

    final minutesByDay = await repository.minutesByDay(
      since: DateTime(2026, 11, 1),
    );

    expect(minutesByDay, {DateTime(2026, 11, 29): 5});
  });
}
