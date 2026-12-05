import 'package:sqflite/sqflite.dart';

import 'package:lucerna/features/reader/domain/interfaces/reading_pace_repository.dart';
import 'package:lucerna/features/reader/domain/models/reading_pace.dart';

class LocalReadingPaceRepository implements ReadingPaceRepository {
  const LocalReadingPaceRepository(this._database);

  static const _startedAtColumn = 'started_at';
  static const _endedAtColumn = 'ended_at';
  static const _startProgressColumn = 'start_progress';
  static const _endProgressColumn = 'end_progress';
  static const _timedSessionsWithProgressMostRecentFirst =
      '''
    SELECT $_startedAtColumn, $_endedAtColumn,
      $_startProgressColumn, $_endProgressColumn
    FROM sessions
    WHERE $_startProgressColumn IS NOT NULL
      AND $_endProgressColumn IS NOT NULL
      AND $_endedAtColumn > $_startedAtColumn
    ORDER BY $_endedAtColumn DESC''';

  final Database _database;

  @override
  Future<ReadingPace> recentPace() async {
    final cursor = await _database.rawQueryCursor(
      _timedSessionsWithProgressMostRecentFirst,
      const [],
    );
    Duration readingTime = Duration.zero;
    double bookProgressGained = 0.0;
    try {
      while (readingTime < ReadingPace.measuredReadingSpan &&
          await cursor.moveNext()) {
        final session = cursor.current;
        readingTime += Duration(
          milliseconds:
              (session[_endedAtColumn]! as int) -
              (session[_startedAtColumn]! as int),
        );
        bookProgressGained +=
            (session[_endProgressColumn]! as num) -
            (session[_startProgressColumn]! as num);
      }
    } finally {
      await cursor.close();
    }
    return ReadingPace.fromRecentReading(
      bookProgressGained: bookProgressGained,
      readingTime: readingTime,
    );
  }
}
