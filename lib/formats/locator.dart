class Locator {
  const Locator({
    required this.bookId,
    required this.chapterIndex,
    required this.chapterProgression,
    required this.bookProgression,
  });

  final String bookId;
  final int chapterIndex;
  final double chapterProgression;
  final double bookProgression;
}
