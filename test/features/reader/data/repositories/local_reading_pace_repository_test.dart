import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/features/reader/data/repositories/local_reading_pace_repository.dart';
import 'package:lucerna/features/reader/domain/models/reading_pace.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late LocalReadingPaceRepository repository;

  setUp(() async {
    database = await AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath);
    repository = LocalReadingPaceRepository(database);
  });

  tearDown(() => database.close());

  Future<void> addSession({
    required DateTime startedAt,
    required Duration duration,
    double? startProgress,
    double? endProgress,
  }) => database.insert('sessions', {
    'book_id': 'walden',
    'started_at': startedAt.millisecondsSinceEpoch,
    'ended_at': startedAt.add(duration).millisecondsSinceEpoch,
    'start_progress': startProgress,
    'end_progress': endProgress,
  });

  test('uses the typical pace with no reading recorded', () async {
    expect(await repository.recentPace(), same(ReadingPace.typical));
  });

  test('measures the pace from timed sessions', () async {
    await addSession(
      startedAt: DateTime(2026, 11, 30, 8),
      duration: const Duration(hours: 1),
      startProgress: 0.1,
      endProgress: 0.2,
    );
    await addSession(
      startedAt: DateTime(2026, 12, 1, 8),
      duration: const Duration(hours: 1),
      startProgress: 0.2,
      endProgress: 0.4,
    );

    final pace = await repository.recentPace();

    expect(pace.bookProgressPerHour, closeTo(0.15, 1e-9));
  });

  test('ignores untimed sessions and sessions without progress', () async {
    await addSession(
      startedAt: DateTime(1970),
      duration: Duration.zero,
      startProgress: 0,
      endProgress: 0.8,
    );
    await addSession(
      startedAt: DateTime(2026, 11, 29, 8),
      duration: const Duration(hours: 3),
    );
    await addSession(
      startedAt: DateTime(2026, 11, 30, 8),
      duration: const Duration(hours: 1),
      startProgress: 0.1,
      endProgress: 0.3,
    );

    final pace = await repository.recentPace();

    expect(pace.bookProgressPerHour, closeTo(0.2, 1e-9));
  });

  test('measures only the most recent ten hours of reading', () async {
    await addSession(
      startedAt: DateTime(2026, 11, 1, 8),
      duration: const Duration(hours: 5),
      startProgress: 0,
      endProgress: 1,
    );
    for (var day = 20; day < 30; day++) {
      await addSession(
        startedAt: DateTime(2026, 11, day, 8),
        duration: const Duration(hours: 1),
        startProgress: 0,
        endProgress: 0.05,
      );
    }

    final pace = await repository.recentPace();

    expect(pace.bookProgressPerHour, closeTo(0.05, 1e-9));
  });
}
