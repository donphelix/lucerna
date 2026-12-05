import 'package:lucerna/features/reader/domain/interfaces/reading_pace_repository.dart';
import 'package:lucerna/features/reader/domain/models/reading_pace.dart';

class FixedReadingPaceRepository implements ReadingPaceRepository {
  const FixedReadingPaceRepository([this.pace = ReadingPace.typical]);

  final ReadingPace pace;

  @override
  Future<ReadingPace> recentPace() async => pace;
}
