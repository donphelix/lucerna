import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/reminder/domain/logic/reading_quotes.dart';
import 'package:lucerna/features/reminder/domain/logic/reminder_messages.dart';

void main() {
  final timeMachine = Book(
    id: 'time-machine',
    title: 'The Time Machine',
    author: 'H. G. Wells',
    formatId: 'epub',
    addedAt: DateTime(2026),
    readingProgress: 0.42,
  );

  Set<String> dailyMessagesOverDays(int dayCount, {Book? book}) => {
    for (int day = 1; day <= dayCount; day++)
      ReminderMessages.daily(
        day: DateTime(2026, 12, day),
        minutesLeft: 30,
        dailyGoalMinutes: 60,
        book: book,
      ),
  };

  test('the daily message changes from day to day', () {
    expect(dailyMessagesOverDays(3, book: timeMachine), {
      '30 min left to reach today\'s 1 h goal. Continue The Time Machine?',
      'The Time Machine is waiting where you left off. '
          '30 min to today\'s goal.',
      'You\'re 42% through The Time Machine. Read on for 30 min?',
    });
  });

  test('the same day always gets the same message', () {
    expect(
      ReminderMessages.daily(
        day: DateTime(2026, 12, 5, 7),
        minutesLeft: 30,
        dailyGoalMinutes: 60,
      ),
      ReminderMessages.daily(
        day: DateTime(2026, 12, 5, 22),
        minutesLeft: 30,
        dailyGoalMinutes: 60,
      ),
    );
  });

  test('says nothing about how far through an unstarted book is', () {
    final Set<String> messages = dailyMessagesOverDays(
      4,
      book: Book(
        id: 'emma',
        title: 'Emma',
        author: 'Jane Austen',
        formatId: 'epub',
        addedAt: DateTime(2026),
      ),
    );

    expect(messages, hasLength(2));
    expect(messages.where((message) => message.contains('%')), isEmpty);
  });

  test('without a book, the daily message is about the goal', () {
    expect(dailyMessagesOverDays(2), {
      '30 min left to reach today\'s 1 h goal.',
      'A few pages today? 30 min to reach your 1 h goal.',
    });
  });

  test('every quote gets its turn before one comes back', () {
    final Set<String> quotes = {
      for (int day = 1; day <= ReadingQuotes.all.length; day++)
        ReminderMessages.morningQuote(day: DateTime(2026, 12, day)),
    };

    expect(quotes, hasLength(ReadingQuotes.all.length));
  });

  test('a day never shows the same quote twice', () {
    final DateTime day = DateTime(2026, 12, 1);

    expect(
      ReminderMessages.morningQuote(day: day),
      isNot(ReminderMessages.daytimeQuote(day: day)),
    );
  });

  test('a quote credits its author and offers the book', () {
    final String message = ReminderMessages.morningQuote(
      day: DateTime(2026, 12, 1),
      book: timeMachine,
    );

    expect(message, matches(RegExp('^“.+” — .+, .+\nContinue ')));
    expect(message, endsWith('Continue The Time Machine?'));
  });

  test('a fresh start names the book', () {
    expect(
      ReminderMessages.freshStart(
        day: DateTime(2026, 12, 1),
        book: timeMachine,
      ),
      contains('The Time Machine'),
    );
  });
}
