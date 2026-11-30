import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/book.dart';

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

  test('is finished at the end with at least 90% read', () {
    expect(bookAt(position: 1, read: 0.9).isFinished, isTrue);
    expect(bookAt(position: 1, read: 0.97).isFinished, isTrue);
  });

  test('is not finished at the end when most of it was skimmed', () {
    final skimmedBook = bookAt(position: 1, read: 0.35);

    expect(skimmedBook.hasReachedEnd, isTrue);
    expect(skimmedBook.isFinished, isFalse);
  });

  test('is not finished before the end, however much was read', () {
    expect(bookAt(position: 0.95, read: 0.95).isFinished, isFalse);
  });
}
