class ChapterPage {
  const ChapterPage({required this.number, required this.count});

  final int number;
  final int count;

  bool get isLastInChapter => number >= count;

  @override
  bool operator ==(Object other) =>
      other is ChapterPage && other.number == number && other.count == count;

  @override
  int get hashCode => Object.hash(number, count);
}
