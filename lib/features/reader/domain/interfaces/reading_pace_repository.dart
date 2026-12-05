import 'package:lucerna/features/reader/domain/models/reading_pace.dart';

abstract interface class ReadingPaceRepository {
  Future<ReadingPace> recentPace();
}
