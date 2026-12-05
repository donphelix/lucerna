import 'package:sqflite/sqflite.dart';

import 'package:lucerna/features/routine/domain/interfaces/session_repository.dart';
import 'package:lucerna/features/routine/domain/models/reading_session.dart';

class LocalSessionRepository implements SessionRepository {
  const LocalSessionRepository(this._database);

  static const _sessionsTable = 'sessions';
  static const _bookIdColumn = 'book_id';
  static const _startedAtColumn = 'started_at';
  static const _endedAtColumn = 'ended_at';
  static const _startProgressColumn = 'start_progress';
  static const _endProgressColumn = 'end_progress';

  final Database _database;

  @override
  Future<void> add(ReadingSession session) => _database.insert(_sessionsTable, {
    _bookIdColumn: session.bookId,
    _startedAtColumn: session.startedAt.millisecondsSinceEpoch,
    _endedAtColumn: session.endedAt.millisecondsSinceEpoch,
    _startProgressColumn: session.startProgress,
    _endProgressColumn: session.endProgress,
  });

  @override
  Future<Map<DateTime, int>> minutesByDay({required DateTime since}) async {
    final rows = await _database.query(
      _sessionsTable,
      columns: [_startedAtColumn, _endedAtColumn],
      where: '$_endedAtColumn > ?',
      whereArgs: [since.millisecondsSinceEpoch],
    );
    final readingTimeByDay = <DateTime, Duration>{};
    for (final row in rows) {
      _addReadingTimeByDay(
        readingTimeByDay,
        from: _laterOf(_dateTimeAt(row[_startedAtColumn]), since),
        to: _dateTimeAt(row[_endedAtColumn]),
      );
    }
    return readingTimeByDay.map(
      (day, readingTime) => MapEntry(day, readingTime.inMinutes),
    );
  }

  @override
  Future<double> progressGainedSince(DateTime since) async {
    final rows = await _database.rawQuery(
      'SELECT TOTAL($_endProgressColumn - $_startProgressColumn) AS gained '
      'FROM $_sessionsTable WHERE $_startedAtColumn >= ?',
      [since.millisecondsSinceEpoch],
    );
    return rows.single['gained']! as double;
  }

  static void _addReadingTimeByDay(
    Map<DateTime, Duration> readingTimeByDay, {
    required DateTime from,
    required DateTime to,
  }) {
    DateTime partStart = from;
    while (partStart.isBefore(to)) {
      final day = DateTime(partStart.year, partStart.month, partStart.day);
      final nextDay = DateTime(day.year, day.month, day.day + 1);
      final partEnd = to.isBefore(nextDay) ? to : nextDay;
      readingTimeByDay[day] =
          (readingTimeByDay[day] ?? Duration.zero) +
          partEnd.difference(partStart);
      partStart = partEnd;
    }
  }

  static DateTime _dateTimeAt(Object? millisecondsSinceEpoch) =>
      DateTime.fromMillisecondsSinceEpoch(millisecondsSinceEpoch! as int);

  static DateTime _laterOf(DateTime first, DateTime second) =>
      first.isAfter(second) ? first : second;
}
