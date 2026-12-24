import 'dart:convert';

import 'package:lucerna/formats/models/chapter_page.dart';
import 'package:lucerna/formats/models/chapter_words.dart';
import 'package:lucerna/formats/models/wheel_scroll.dart';

sealed class ReaderScriptMessage {
  const ReaderScriptMessage();

  factory ReaderScriptMessage.parse(String rawMessage) {
    try {
      return switch (jsonDecode(rawMessage)) {
        {'type': 'ready'} => const ChapterReady(),
        {'type': 'position', 'progression': final num progression} &&
            final Map<String, Object?> position =>
          PositionReported(
            progression.toDouble().clamp(0, 1),
            chapterPage: _chapterPageIn(position),
            chapterWords: _chapterWordsIn(position),
          ),
        {'type': 'click', 'across': final num fractionAcross} => PageClicked(
          fractionAcross.toDouble().clamp(0, 1),
        ),
        {
          'type': 'wheel',
          'forward': final num forwardDistance,
          'movesPage': final bool movesPage,
        } =>
          WheelScrolled(
            WheelScroll(forwardDistance.toDouble(), movesPage: movesPage),
          ),
        {'type': 'end'} => const ReachedChapterEnd(),
        {'type': 'start'} => const ReachedChapterStart(),
        _ => const UnrecognizedMessage(),
      };
    } on FormatException {
      return const UnrecognizedMessage();
    }
  }
}

ChapterPage? _chapterPageIn(Map<String, Object?> position) =>
    switch (position) {
      {'page': final int pageNumber, 'pages': final int pageCount} =>
        ChapterPage(number: pageNumber, count: pageCount),
      _ => null,
    };

ChapterWords? _chapterWordsIn(Map<String, Object?> position) =>
    switch (position) {
      {'wordIndex': final int wordIndex, 'wordCount': final int wordCount}
          when wordIndex >= 0 && wordCount >= 0 =>
        ChapterWords(
          wordsBeforePosition: wordIndex.clamp(0, wordCount),
          wordCount: wordCount,
        ),
      _ => null,
    };

final class ChapterReady extends ReaderScriptMessage {
  const ChapterReady();
}

final class PositionReported extends ReaderScriptMessage {
  const PositionReported(
    this.chapterProgression, {
    this.chapterPage,
    this.chapterWords,
  });

  final double chapterProgression;
  final ChapterPage? chapterPage;
  final ChapterWords? chapterWords;
}

final class PageClicked extends ReaderScriptMessage {
  const PageClicked(this.fractionAcross);

  final double fractionAcross;
}

final class WheelScrolled extends ReaderScriptMessage {
  const WheelScrolled(this.wheelScroll);

  final WheelScroll wheelScroll;
}

final class ReachedChapterEnd extends ReaderScriptMessage {
  const ReachedChapterEnd();
}

final class ReachedChapterStart extends ReaderScriptMessage {
  const ReachedChapterStart();
}

final class UnrecognizedMessage extends ReaderScriptMessage {
  const UnrecognizedMessage();
}
