class ReadingQuote {
  const ReadingQuote({
    required this.words,
    required this.author,
    required this.source,
  });

  final String words;
  final String author;
  final String source;

  String get withCredit => '“$words” — $author, $source';
}
