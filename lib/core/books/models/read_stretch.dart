import 'dart:math';

class ReadStretch {
  const ReadStretch({required this.start, required this.end});

  static const bookStart = 0.0;
  static const bookEnd = 1.0;

  final double start;
  final double end;

  double get length => end - start;

  bool get isEmpty => end <= start;

  bool overlaps(ReadStretch other) => other.start <= end && start <= other.end;

  ReadStretch joinedWith(ReadStretch other) =>
      ReadStretch(start: min(start, other.start), end: max(end, other.end));

  ReadStretch keptInsideBook() => ReadStretch(
    start: start.clamp(bookStart, bookEnd),
    end: end.clamp(bookStart, bookEnd),
  );
}
