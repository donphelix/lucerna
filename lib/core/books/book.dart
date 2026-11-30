class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.formatId,
    required this.addedAt,
    this.coverPath,
    this.readingProgress = 0,
    this.readFraction = 0,
  });

  static const endOfBookProgress = 0.999;
  static const finishedReadFraction = 0.9;

  final String id;
  final String title;
  final String author;
  final String formatId;
  final DateTime addedAt;
  final String? coverPath;
  final double readingProgress;
  final double readFraction;

  bool get hasCover => coverPath != null;

  bool get hasReachedEnd => readingProgress >= endOfBookProgress;

  bool get isFinished => hasReachedEnd && readFraction >= finishedReadFraction;
}
