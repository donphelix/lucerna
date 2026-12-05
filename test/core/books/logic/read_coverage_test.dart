import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/logic/read_coverage.dart';
import 'package:lucerna/core/books/models/read_stretch.dart';

void main() {
  test('adds up separate stretches read', () {
    expect(
      ReadCoverage.fractionOf(const [
        ReadStretch(start: 0.1, end: 0.2),
        ReadStretch(start: 0.5, end: 0.6),
      ]),
      closeTo(0.2, 1e-9),
    );
  });

  test('counts a stretch read twice only once', () {
    expect(
      ReadCoverage.fractionOf(const [
        ReadStretch(start: 0.1, end: 0.3),
        ReadStretch(start: 0.2, end: 0.4),
        ReadStretch(start: 0.1, end: 0.3),
      ]),
      closeTo(0.3, 1e-9),
    );
  });

  test('ignores empty stretches and keeps within the book', () {
    expect(
      ReadCoverage.fractionOf(const [
        ReadStretch(start: 0.5, end: 0.5),
        ReadStretch(start: 0.9, end: 1.2),
        ReadStretch(start: -0.1, end: 0.1),
      ]),
      closeTo(0.2, 1e-9),
    );
  });

  test('is zero for a book never read', () {
    expect(ReadCoverage.fractionOf(const []), 0);
  });
}
