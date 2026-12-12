import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/library/domain/models/book_reading_history.dart';

class FinishedBookSummary {
  const FinishedBookSummary({
    required this.book,
    required this.readingMinutes,
    required this.daysTaken,
    required this.finishedOn,
  });

  factory FinishedBookSummary.of(
    Book book,
    BookReadingHistory history,
    DateTime finishedAt,
  ) {
    final startedAt = history.firstReadAt ?? book.addedAt;
    final firstDay = DateTime.utc(
      startedAt.year,
      startedAt.month,
      startedAt.day,
    );
    final finishedDay = DateTime.utc(
      finishedAt.year,
      finishedAt.month,
      finishedAt.day,
    );
    return FinishedBookSummary(
      book: book,
      readingMinutes: history.readingTime.inMinutes,
      daysTaken: finishedDay.difference(firstDay).inDays + 1,
      finishedOn: finishedAt,
    );
  }

  bool get hasReadingTime => readingMinutes > 0;

  final Book book;
  final int readingMinutes;
  final int daysTaken;
  final DateTime finishedOn;
}
