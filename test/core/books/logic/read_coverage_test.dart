import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/logic/read_coverage.dart';

void main() {
  test('adds up separate stretches read', () {
    expect(
      ReadCoverage.fractionOf(const [(0.1, 0.2), (0.5, 0.6)]),
      closeTo(0.2, 1e-9),
    );
  });

  test('counts a stretch read twice only once', () {
    expect(
      ReadCoverage.fractionOf(const [(0.1, 0.3), (0.2, 0.4), (0.1, 0.3)]),
      closeTo(0.3, 1e-9),
    );
  });

  test('ignores empty stretches and keeps within the book', () {
    expect(
      ReadCoverage.fractionOf(const [(0.5, 0.5), (0.9, 1.2), (-0.1, 0.1)]),
      closeTo(0.2, 1e-9),
    );
  });

  test('is zero for a book never read', () {
    expect(ReadCoverage.fractionOf(const []), 0);
  });
}
