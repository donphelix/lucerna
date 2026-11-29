import 'package:lucerna/features/routine/domain/reading_session.dart';
import 'package:lucerna/features/routine/domain/session_repository.dart';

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
