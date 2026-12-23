import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/formatting/reading_time_format.dart';
import 'package:lucerna/features/reminder/domain/logic/reading_quotes.dart';
import 'package:lucerna/features/reminder/domain/models/reading_quote.dart';

abstract final class ReminderMessages {
  static const morningTitle = 'Good morning. Read a few pages?';
  static const daytimeTitle = 'Time for a reading break?';
  static const readingTitle = 'Time to read';
  static const followUpTitle = 'Still time to read today';
  static const freshStartTitle = 'A fresh start';
  static const pausedTitle = 'Reminders paused';

  static String streakTitle(int streakDays) =>
      'Keep your $streakDays-day streak';

  static String morningQuote({required DateTime day, Book? book}) =>
      _quoteFor(_daysSinceEpoch(day) * _quotesPerDay, book);

  static String daytimeQuote({required DateTime day, Book? book}) =>
      _quoteFor(_daysSinceEpoch(day) * _quotesPerDay + 1, book);

  static String _quoteFor(int quoteNumber, Book? book) {
    final ReadingQuote quote =
        ReadingQuotes.all[quoteNumber % ReadingQuotes.all.length];
    return book == null
        ? quote.withCredit
        : '${quote.withCredit}\nContinue ${book.title}?';
  }

  static String daily({
    required DateTime day,
    required int minutesLeft,
    required int dailyGoalMinutes,
    Book? book,
  }) {
    final String left = ReadingTimeFormat.full(minutesLeft);
    final String goal = ReadingTimeFormat.full(dailyGoalMinutes);
    if (book == null) {
      return _pick(day, [
        '$left left to reach today\'s $goal goal.',
        'A few pages today? $left to reach your $goal goal.',
      ]);
    }
    final int percentThrough = (book.readingProgress * _percent).floor();
    return _pick(day, [
      '$left left to reach today\'s $goal goal. Continue ${book.title}?',
      '${book.title} is waiting where you left off. $left to today\'s goal.',
      if (percentThrough > 0)
        'You\'re $percentThrough% through ${book.title}. '
            'Read on for $left?',
    ]);
  }

  static String followUp({
    required int streakDays,
    required int minutesLeft,
    required int dailyGoalMinutes,
    Book? book,
  }) {
    final String left = ReadingTimeFormat.full(minutesLeft);
    if (streakDays == 0) {
      final String goal = ReadingTimeFormat.full(dailyGoalMinutes);
      final String timeLeft = '$left left to reach today\'s $goal goal.';
      return book == null ? timeLeft : '$timeLeft Continue ${book.title}?';
    }
    final String keepsItGoing =
        'It ends at midnight; $left of reading keeps it going.';
    return book == null
        ? keepsItGoing
        : '$keepsItGoing Continue ${book.title}?';
  }

  static String freshStart({required DateTime day, Book? book}) {
    if (book == null) {
      return _pick(day, [
        'Start again with a few minutes of reading today.',
        'A new day for reading. Pick a book and read a few pages.',
      ]);
    }
    return _pick(day, [
      'Start again with a few pages of ${book.title} today.',
      'Pick up ${book.title} where you left off. A few pages is a start.',
    ]);
  }

  static const paused =
      'This is the last reminder for now. Open Lucerna to start them again.';

  static String _pick(DateTime day, List<String> variants) =>
      variants[_daysSinceEpoch(day) % variants.length];

  static int _daysSinceEpoch(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day).difference(_epoch).inDays;

  static final DateTime _epoch = DateTime.utc(1970);
  static const _percent = 100;
  static const _quotesPerDay = 2;
}
