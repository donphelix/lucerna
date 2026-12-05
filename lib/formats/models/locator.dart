import 'package:lucerna/formats/models/chapter_words.dart';

class Locator {
  const Locator({
    required this.bookId,
    required this.chapterIndex,
    required this.chapterProgression,
    required this.bookProgression,
    this.chapterWords,
  });

  final String bookId;
  final int chapterIndex;
  final double chapterProgression;
  final double bookProgression;
  final ChapterWords? chapterWords;
}
