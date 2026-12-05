import 'package:lucerna/core/books/models/read_stretch.dart';

abstract final class ReadCoverage {
  static double fractionOf(Iterable<ReadStretch> readStretches) {
    double fractionRead = 0.0;
    for (final ReadStretch part in _partsRead(readStretches)) {
      fractionRead += part.length;
    }

    return fractionRead;
  }

  static List<ReadStretch> _partsRead(Iterable<ReadStretch> readStretches) {
    final List<ReadStretch> parts = [];
    for (final ReadStretch stretch in _fromBeginningOfBook(readStretches)) {
      if (parts.isNotEmpty && parts.last.overlaps(stretch)) {
        parts.add(parts.removeLast().joinedWith(stretch));
      } else {
        parts.add(stretch);
      }
    }

    return parts;
  }

  static List<ReadStretch> _fromBeginningOfBook(
    Iterable<ReadStretch> readStretches,
  ) {
    final List<ReadStretch> stretches = readStretches
        .map((stretch) => stretch.keptInsideBook())
        .where((stretch) => !stretch.isEmpty)
        .toList();
    stretches.sort((first, second) => first.start.compareTo(second.start));

    return stretches;
  }
}
