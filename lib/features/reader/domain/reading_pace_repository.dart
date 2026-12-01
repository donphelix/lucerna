import 'package:lucerna/features/reader/domain/reading_pace.dart';

abstract interface class ReadingPaceRepository {
  Future<ReadingPace> recentPace();
}
