import 'dart:math';

typedef ReadStretch = ({double start, double end});

abstract final class ReadCoverage {
  static const _bookStart = 0.0;
  static const _bookEnd = 1.0;

  static double fractionOf(Iterable<ReadStretch> readStretches) {
    double fractionRead = 0.0;
    double readUpTo = _bookStart;
    for (final stretch in _inReadingOrder(readStretches)) {
      if (stretch.end <= readUpTo) {
        continue;
      }

      final newlyReadFrom = max(stretch.start, readUpTo);
      fractionRead += stretch.end - newlyReadFrom;
      readUpTo = stretch.end;
    }

    return fractionRead;
  }

  static List<ReadStretch> _inReadingOrder(Iterable<ReadStretch> stretches) =>
      stretches.map(_keptInsideBook).where(_isNotEmpty).toList()
        ..sort((first, second) => first.start.compareTo(second.start));

  static ReadStretch _keptInsideBook(ReadStretch stretch) => (
    start: stretch.start.clamp(_bookStart, _bookEnd),
    end: stretch.end.clamp(_bookStart, _bookEnd),
  );

  static bool _isNotEmpty(ReadStretch stretch) => stretch.end > stretch.start;
}
