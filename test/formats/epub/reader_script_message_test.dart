import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/formats/chapter_page.dart';
import 'package:lucerna/formats/epub/reader_script_message.dart';

void main() {
  test('reads each message the reader script sends', () {
    expect(ReaderScriptMessage.parse('{"type":"ready"}'), isA<ChapterReady>());
    expect(
      ReaderScriptMessage.parse('{"type":"end"}'),
      isA<ReachedChapterEnd>(),
    );
    expect(
      ReaderScriptMessage.parse('{"type":"start"}'),
      isA<ReachedChapterStart>(),
    );
  });

  test('reads a reported position', () {
    final message = ReaderScriptMessage.parse(
      '{"type":"position","progression":0.4}',
    );

    expect(
      message,
      isA<PositionReported>().having(
        (position) => position.chapterProgression,
        'chapterProgression',
        0.4,
      ),
    );
  });

  test('reads the page number reported with a position', () {
    final message = ReaderScriptMessage.parse(
      '{"type":"position","progression":0.5,"page":3,"pages":5}',
    );

    expect(
      (message as PositionReported).chapterPage,
      const ChapterPage(number: 3, count: 5),
    );
  });

  test(
    'keeps a reported position between the start and end of the chapter',
    () {
      final message = ReaderScriptMessage.parse(
        '{"type":"position","progression":1.7}',
      );

      expect((message as PositionReported).chapterProgression, 1);
    },
  );

  test('treats anything else as unrecognized', () {
    for (final rawMessage in [
      'not json',
      '{"type":"dance"}',
      '{"type":"position"}',
      '[1,2]',
    ]) {
      expect(
        ReaderScriptMessage.parse(rawMessage),
        isA<UnrecognizedMessage>(),
        reason: rawMessage,
      );
    }
  });
}
