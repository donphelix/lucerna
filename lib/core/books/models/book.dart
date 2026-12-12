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
    this.isFavourite = false,
    this.finishedAt,
    this.setAsideAt,
    this.lastReadAt,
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
  final bool isFavourite;
  final DateTime? finishedAt;
  final DateTime? setAsideAt;
  final DateTime? lastReadAt;

  bool get hasCover => coverPath != null;

  bool get hasReachedEnd => readingProgress >= endOfBookProgress;

  bool get hasBeenReadThrough =>
      hasReachedEnd && readFraction >= finishedReadFraction;

  bool get isFinished => finishedAt != null;

  bool get isSetAside => setAsideAt != null;

  bool get isStarted => lastReadAt != null || readingProgress > 0;

  bool get isInProgress => isStarted && !isFinished;

  Book copyWith({
    double? readingProgress,
    double? readFraction,
    bool? isFavourite,
    DateTime? finishedAt,
    DateTime? setAsideAt,
    bool clearFinished = false,
    bool clearSetAside = false,
  }) => Book(
    id: id,
    title: title,
    author: author,
    formatId: formatId,
    addedAt: addedAt,
    coverPath: coverPath,
    readingProgress: readingProgress ?? this.readingProgress,
    readFraction: readFraction ?? this.readFraction,
    isFavourite: isFavourite ?? this.isFavourite,
    finishedAt: clearFinished ? null : finishedAt ?? this.finishedAt,
    setAsideAt: clearSetAside ? null : setAsideAt ?? this.setAsideAt,
    lastReadAt: lastReadAt,
  );
}
