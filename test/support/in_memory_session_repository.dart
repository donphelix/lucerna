import 'package:lucerna/interfaces/session_repository.dart';
import 'package:lucerna/models/reading_session.dart';

class InMemorySessionRepository implements SessionRepository {
  InMemorySessionRepository([Map<DateTime, int> minutesByDay = const {}])
    : reportedMinutesByDay = {...minutesByDay};

  final Map<DateTime, int> reportedMinutesByDay;
  final addedSessions = <ReadingSession>[];

  @override
  Future<void> add(ReadingSession session) async => addedSessions.add(session);

  @override
  Future<Map<DateTime, int>> minutesByDay({required DateTime since}) async =>
      reportedMinutesByDay;
}
