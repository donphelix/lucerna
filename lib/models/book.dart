class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.formatId,
    required this.addedAt,
    this.coverPath,
    this.readingProgress = 0,
  });

  final String id;
  final String title;
  final String author;
  final String formatId;
  final DateTime addedAt;
  final String? coverPath;
  final double readingProgress;

  bool get hasCover => coverPath != null;
}
