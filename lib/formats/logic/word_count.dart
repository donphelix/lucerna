abstract final class WordCount {
  static final _wordSeparator = RegExp(r'\s+');

  static int of(String text) {
    final String trimmedText = text.trim();
    if (trimmedText.isEmpty) {
      return 0;
    }
    return trimmedText.split(_wordSeparator).length;
  }
}
