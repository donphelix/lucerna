import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';

void main() {
  Book bookAt({required double position, required double read}) => Book(
    id: 'walden',
    title: 'Walden',
    author: 'Henry David Thoreau',
    formatId: 'epub',
    addedAt: DateTime(2026),
    readingProgress: position,
    readFraction: read,
  );

  test('is read through at the end with at least 90% read', () {
    expect(bookAt(position: 1, read: 0.9).hasBeenReadThrough, isTrue);
    expect(bookAt(position: 1, read: 0.97).hasBeenReadThrough, isTrue);
  });

  test('is not finished at the end when most of it was skimmed', () {
    final skimmedBook = bookAt(position: 1, read: 0.35);

    expect(skimmedBook.hasReachedEnd, isTrue);
    expect(skimmedBook.hasBeenReadThrough, isFalse);
  });

  test('is not finished before the end, however much was read', () {
    expect(bookAt(position: 0.95, read: 0.95).hasBeenReadThrough, isFalse);
  });

  test('stays finished once marked, even when read again from the start', () {
    final rereadBook = bookAt(
      position: 0.1,
      read: 1,
    ).copyWith(finishedAt: DateTime(2026, 12));

    expect(rereadBook.isFinished, isTrue);
    expect(rereadBook.isInProgress, isFalse);
  });
}
