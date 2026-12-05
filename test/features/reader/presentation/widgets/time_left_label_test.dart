import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/reader/domain/models/time_left.dart';
import 'package:lucerna/features/reader/presentation/widgets/time_left_label.dart';

void main() {
  test('shows the time left and the days it takes at the goal', () {
    expect(
      TimeLeftLabel.of(const TimeLeft(minutes: 270, dailyGoalMinutes: 180)),
      'About 4 h 30 min left · 2 days at your goal',
    );
  });

  test('says one day in the singular', () {
    expect(
      TimeLeftLabel.of(const TimeLeft(minutes: 45, dailyGoalMinutes: 60)),
      'About 45 min left · 1 day at your goal',
    );
  });
}
