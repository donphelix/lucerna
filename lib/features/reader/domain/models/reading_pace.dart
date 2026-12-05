class ReadingPace {
  const ReadingPace({required this.bookProgressPerHour});

  factory ReadingPace.fromRecentReading({
    required double bookProgressGained,
    required Duration readingTime,
  }) {
    final hasEnoughReading =
        readingTime >= shortestMeasuredReading && bookProgressGained > 0;
    if (!hasEnoughReading) {
      return typical;
    }
    return ReadingPace(
      bookProgressPerHour:
          bookProgressGained * Duration.secondsPerHour / readingTime.inSeconds,
    );
  }

  static const typicalHoursPerBook = 6;
  static const typical = ReadingPace(
    bookProgressPerHour: 1 / typicalHoursPerBook,
  );
  static const measuredReadingSpan = Duration(hours: 10);
  static const shortestMeasuredReading = Duration(minutes: 30);

  final double bookProgressPerHour;

  Duration timeToRead(double bookProgress) => Duration(
    seconds: (bookProgress / bookProgressPerHour * Duration.secondsPerHour)
        .round(),
  );
}
