import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/book_server/chapter_document.dart';
import 'package:lucerna/core/book_server/content_types.dart';

void main() {
  const headMarkup = '<link rel="stylesheet" href="/reader.css"/>';

  test('keeps well-formed XHTML as XHTML', () {
    const chapter = ChapterDocument(
      filePath: 'chapter.xhtml',
      markup:
          '<html><head></head><body><p>Hello &amp; welcome</p></body></html>',
    );

    expect(chapter.contentType.subType, 'xhtml+xml');
  });

  test('serves XHTML with HTML-only entities as HTML', () {
    const chapter = ChapterDocument(
      filePath: 'chapter.xhtml',
      markup: '<html><head></head><body><p>Hello&nbsp;there</p></body></html>',
    );

    expect(chapter.contentType.mimeType, ContentTypes.html.mimeType);
  });

  test('serves malformed XHTML as HTML', () {
    const chapter = ChapterDocument(
      filePath: 'chapter.xhtml',
      markup: '<html><head></head><body><p>Unclosed<br></body></html>',
    );

    expect(chapter.contentType.mimeType, ContentTypes.html.mimeType);
  });

  test('injects head markup before the closing head tag', () {
    const chapter = ChapterDocument(
      filePath: 'chapter.html',
      markup: '<html><HEAD><title>One</title></HEAD><body></body></html>',
    );

    expect(
      chapter.withInjectedHeadMarkup(headMarkup),
      '<html><HEAD><title>One</title>$headMarkup</HEAD><body></body></html>',
    );
  });

  test('injects before the closing body tag when there is no head', () {
    const chapter = ChapterDocument(
      filePath: 'chapter.html',
      markup: '<body><p>One</p></body>',
    );

    expect(
      chapter.withInjectedHeadMarkup(headMarkup),
      '<body><p>One</p>$headMarkup</body>',
    );
  });

  test('leaves markup without head or body unchanged', () {
    const chapter = ChapterDocument(
      filePath: 'chapter.html',
      markup: '<p>One</p>',
    );

    expect(chapter.withInjectedHeadMarkup(headMarkup), '<p>One</p>');
  });
}
