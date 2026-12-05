import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/read_stretch.dart';

void main() {
  test('measures its length', () {
    expect(const ReadStretch(start: 0.2, end: 0.5).length, closeTo(0.3, 1e-9));
  });

  test('is empty when it does not move forward', () {
    expect(const ReadStretch(start: 0.4, end: 0.4).isEmpty, isTrue);
    expect(const ReadStretch(start: 0.4, end: 0.3).isEmpty, isTrue);
    expect(const ReadStretch(start: 0.3, end: 0.4).isEmpty, isFalse);
  });

  test('overlaps a stretch it shares or touches, not one further on', () {
    const stretch = ReadStretch(start: 0.2, end: 0.4);

    expect(stretch.overlaps(const ReadStretch(start: 0.3, end: 0.6)), isTrue);
    expect(stretch.overlaps(const ReadStretch(start: 0.4, end: 0.6)), isTrue);
    expect(stretch.overlaps(const ReadStretch(start: 0.5, end: 0.6)), isFalse);
  });

  test('joins with another stretch into one covering both', () {
    final joined = const ReadStretch(
      start: 0.2,
      end: 0.4,
    ).joinedWith(const ReadStretch(start: 0.3, end: 0.6));

    expect(joined.start, 0.2);
    expect(joined.end, 0.6);
  });

  test('is kept inside the book', () {
    final kept = const ReadStretch(start: -0.1, end: 1.2).keptInsideBook();

    expect(kept.start, ReadStretch.bookStart);
    expect(kept.end, ReadStretch.bookEnd);
  });
}
