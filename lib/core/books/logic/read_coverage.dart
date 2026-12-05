import 'dart:math';

abstract final class ReadCoverage {
  static double fractionOf(Iterable<(double, double)> readStretches) {
    final sortedStretches = [
      for (final (start, end) in readStretches)
        if (end > start) (start.clamp(0.0, 1.0), end.clamp(0.0, 1.0)),
    ]..sort((first, second) => first.$1.compareTo(second.$1));
    var coveredFraction = 0.0;
    var coveredUntil = 0.0;
    for (final (start, end) in sortedStretches) {
      final uncoveredStart = max(start, coveredUntil);
      if (end > uncoveredStart) {
        coveredFraction += end - uncoveredStart;
        coveredUntil = end;
      }
    }
    return coveredFraction;
  }
}
