class ChapterWords {
  const ChapterWords({
    required this.wordsBeforePosition,
    required this.wordCount,
  });

  final int wordsBeforePosition;
  final int wordCount;

  int get wordsAfterPosition => wordCount - wordsBeforePosition;

  ChapterWords atWord(int wordIndex) =>
      ChapterWords(wordsBeforePosition: wordIndex, wordCount: wordCount);
}
