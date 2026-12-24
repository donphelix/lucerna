import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/formats/epub/display/reader_script_message.dart';
import 'package:lucerna/formats/models/chapter_page.dart';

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

  test('reads the words around a reported position', () {
    final message = ReaderScriptMessage.parse(
      '{"type":"position","progression":0.4,"page":3,"pages":9,'
      '"wordIndex":520,"wordCount":2400}',
    );

    final position = message as PositionReported;
    expect(position.chapterWords?.wordsBeforePosition, 520);
    expect(position.chapterWords?.wordsAfterPosition, 1880);
    expect(position.chapterPage, const ChapterPage(number: 3, count: 9));
  });

  test('leaves the words out when the script does not report them', () {
    final message = ReaderScriptMessage.parse(
      '{"type":"position","progression":0.4}',
    );

    expect((message as PositionReported).chapterWords, isNull);
  });

  test('reads mouse clicks and wheel scrolling', () {
    final click = ReaderScriptMessage.parse('{"type":"click","across":0.25}');

    expect((click as PageClicked).fractionAcross, 0.25);
    final wheel = ReaderScriptMessage.parse(
      '{"type":"wheel","forward":-12,"movesPage":true}',
    );
    final wheelScroll = (wheel as WheelScrolled).wheelScroll;
    expect(wheelScroll.forwardDistance, -12);
    expect(wheelScroll.movesPage, isTrue);
  });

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
