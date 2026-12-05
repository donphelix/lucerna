import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/library/domain/models/book_reading_history.dart';
import 'package:lucerna/features/library/domain/models/finished_book_summary.dart';

void main() {
  final timeMachine = Book(
    id: 'time-machine',
    title: 'The Time Machine',
    author: 'H. G. Wells',
    formatId: 'epub',
    addedAt: DateTime(2026, 11, 20),
  );

  test('counts the days from the first reading to the finish', () {
    final summary = FinishedBookSummary.of(
      timeMachine,
      BookReadingHistory(
        readingTime: const Duration(hours: 4, minutes: 20, seconds: 30),
        firstReadAt: DateTime(2026, 11, 29, 23, 50),
      ),
      DateTime(2026, 12, 4, 0, 10),
    );

    expect(summary.readingMinutes, 260);
    expect(summary.daysTaken, 6);
    expect(summary.finishedOn, DateTime(2026, 12, 4, 0, 10));
  });

  test('counts from the day the book was added without timed reading', () {
    final summary = FinishedBookSummary.of(
      timeMachine,
      BookReadingHistory.none,
      DateTime(2026, 11, 20, 22),
    );

    expect(summary.daysTaken, 1);
  });
}
