import 'package:sqflite/sqflite.dart';

import 'package:lucerna/features/routine/domain/reading_session.dart';
import 'package:lucerna/features/routine/domain/session_repository.dart';

class LocalSessionRepository implements SessionRepository {
  const LocalSessionRepository(this._database);

  static const _sessionsTable = 'sessions';
  static const _bookIdColumn = 'book_id';
  static const _startedAtColumn = 'started_at';
  static const _endedAtColumn = 'ended_at';

  final Database _database;

  @override
  Future<void> add(ReadingSession session) => _database.insert(_sessionsTable, {
    _bookIdColumn: session.bookId,
    _startedAtColumn: session.startedAt.millisecondsSinceEpoch,
    _endedAtColumn: session.endedAt.millisecondsSinceEpoch,
  });

  @override
  Future<Map<DateTime, int>> minutesByDay({required DateTime since}) async {
    final rows = await _database.query(
      _sessionsTable,
      columns: [_startedAtColumn, _endedAtColumn],
      where: '$_startedAtColumn >= ?',
      whereArgs: [since.millisecondsSinceEpoch],
    );
    final readingTimeByDay = <DateTime, Duration>{};
    for (final row in rows) {
      final startedAt = DateTime.fromMillisecondsSinceEpoch(
        row[_startedAtColumn] as int,
      );
      final endedAt = DateTime.fromMillisecondsSinceEpoch(
        row[_endedAtColumn] as int,
      );
      final day = DateTime(startedAt.year, startedAt.month, startedAt.day);
      readingTimeByDay[day] =
          (readingTimeByDay[day] ?? Duration.zero) +
          endedAt.difference(startedAt);
    }
    return readingTimeByDay.map(
      (day, readingTime) => MapEntry(day, readingTime.inMinutes),
    );
  }
}
