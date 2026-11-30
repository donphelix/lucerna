import 'dart:convert';

import 'package:lucerna/formats/chapter_page.dart';

sealed class ReaderScriptMessage {
  const ReaderScriptMessage();

  factory ReaderScriptMessage.parse(String rawMessage) {
    try {
      return switch (jsonDecode(rawMessage)) {
        {'type': 'ready'} => const ChapterReady(),
        {
          'type': 'position',
          'progression': final num progression,
          'page': final int pageNumber,
          'pages': final int pageCount,
        } =>
          PositionReported(
            progression.toDouble().clamp(0, 1),
            chapterPage: ChapterPage(number: pageNumber, count: pageCount),
          ),
        {'type': 'position', 'progression': final num progression} =>
          PositionReported(progression.toDouble().clamp(0, 1)),
        {'type': 'end'} => const ReachedChapterEnd(),
        {'type': 'start'} => const ReachedChapterStart(),
        _ => const UnrecognizedMessage(),
      };
    } on FormatException {
      return const UnrecognizedMessage();
    }
  }
}

final class ChapterReady extends ReaderScriptMessage {
  const ChapterReady();
}

final class PositionReported extends ReaderScriptMessage {
  const PositionReported(this.chapterProgression, {this.chapterPage});

  final double chapterProgression;
  final ChapterPage? chapterPage;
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
