class BookReadingHistory {
  const BookReadingHistory({required this.readingTime, this.firstReadAt});

  static const none = BookReadingHistory(readingTime: Duration.zero);

  final Duration readingTime;
  final DateTime? firstReadAt;
}
