class ReadingSession {
  const ReadingSession({
    required this.bookId,
    required this.startedAt,
    required this.endedAt,
    required this.startProgress,
    required this.endProgress,
  });

  final String bookId;
  final DateTime startedAt;
  final DateTime endedAt;
  final double startProgress;
  final double endProgress;

  Duration get duration => endedAt.difference(startedAt);

  double get progressGained => endProgress - startProgress;
}
