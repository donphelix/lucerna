import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/reader/domain/models/reading_pace.dart';

void main() {
  test('measures the book progress gained per hour of reading', () {
    final pace = ReadingPace.fromRecentReading(
      bookProgressGained: 0.3,
      readingTime: const Duration(hours: 2),
    );

    expect(pace.bookProgressPerHour, closeTo(0.15, 1e-9));
  });

  test('uses the typical pace until there is enough reading', () {
    final pace = ReadingPace.fromRecentReading(
      bookProgressGained: 0.05,
      readingTime:
          ReadingPace.shortestMeasuredReading - const Duration(minutes: 1),
    );

    expect(pace, same(ReadingPace.typical));
  });

  test('uses the typical pace when reading gained no progress', () {
    final pace = ReadingPace.fromRecentReading(
      bookProgressGained: 0,
      readingTime: const Duration(hours: 3),
    );

    expect(pace, same(ReadingPace.typical));
  });

  test('the typical pace reads a whole book in the typical hours', () {
    expect(
      ReadingPace.typical.timeToRead(1),
      const Duration(hours: ReadingPace.typicalHoursPerBook),
    );
  });

  test('time to read follows the pace', () {
    const pace = ReadingPace(bookProgressPerHour: 0.2);

    expect(pace.timeToRead(0.5), const Duration(hours: 2, minutes: 30));
  });
}
