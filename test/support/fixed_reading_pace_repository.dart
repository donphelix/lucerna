import 'package:lucerna/features/reader/domain/reading_pace.dart';
import 'package:lucerna/features/reader/domain/reading_pace_repository.dart';

class FixedReadingPaceRepository implements ReadingPaceRepository {
  const FixedReadingPaceRepository([this.pace = ReadingPace.typical]);

  final ReadingPace pace;

  @override
  Future<ReadingPace> recentPace() async => pace;
}
