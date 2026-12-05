import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/reader/domain/logic/time_left_estimator.dart';
import 'package:lucerna/features/reader/domain/models/reading_pace.dart';

void main() {
  const tenPercentAnHour = ReadingPace(bookProgressPerHour: 0.1);

  test('estimates the time to read the rest of the book', () {
    const estimator = TimeLeftEstimator(
      pace: tenPercentAnHour,
      dailyGoalMinutes: 180,
    );

    final timeLeft = estimator.timeLeftAt(0.55)!;

    expect(timeLeft.minutes, 270);
    expect(timeLeft.daysAtGoal, 2);
  });

  test('rounds the time left up to whole steps of minutes', () {
    const estimator = TimeLeftEstimator(
      pace: tenPercentAnHour,
      dailyGoalMinutes: 60,
    );

    expect(estimator.timeLeftAt(0.999 - 0.0035)!.minutes, 5);
    expect(estimator.timeLeftAt(0.5 - 0.001)!.minutes, 305);
  });

  test('counts a part of a day at the goal as a whole day', () {
    const estimator = TimeLeftEstimator(
      pace: tenPercentAnHour,
      dailyGoalMinutes: 60,
    );

    expect(estimator.timeLeftAt(0.95)!.daysAtGoal, 1);
    expect(estimator.timeLeftAt(0.85)!.daysAtGoal, 2);
  });

  test('has no time left at the end of the book', () {
    const estimator = TimeLeftEstimator(
      pace: tenPercentAnHour,
      dailyGoalMinutes: 60,
    );

    expect(estimator.timeLeftAt(0.999), isNull);
  });

  test('treats a missing daily goal as the shortest goal', () {
    const estimator = TimeLeftEstimator(
      pace: tenPercentAnHour,
      dailyGoalMinutes: 0,
    );

    expect(estimator.timeLeftAt(0.9)!.daysAtGoal, 60);
  });
}
