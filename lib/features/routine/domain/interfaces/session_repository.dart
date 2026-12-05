import 'package:lucerna/features/routine/domain/models/reading_session.dart';

abstract interface class SessionRepository {
  Future<void> add(ReadingSession session);

  Future<Map<DateTime, int>> minutesByDay({required DateTime since});

  Future<double> progressGainedSince(DateTime since);
}
