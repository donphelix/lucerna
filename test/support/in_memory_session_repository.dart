import 'package:lucerna/features/routine/domain/interfaces/session_repository.dart';
import 'package:lucerna/features/routine/domain/models/reading_session.dart';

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

  @override
  Future<double> progressGainedSince(DateTime since) async => [
    for (final session in addedSessions)
      if (!session.startedAt.isBefore(since)) session.progressGained,
  ].fold<double>(0, (total, progressGained) => total + progressGained);
}
