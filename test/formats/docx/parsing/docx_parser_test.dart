import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/formats/docx/parsing/docx_chapter_splitter.dart';
import 'package:lucerna/formats/docx/parsing/docx_parser.dart';
import 'package:lucerna/formats/epub/parsing/epub_manifest.dart';
import 'package:lucerna/formats/models/book_metadata.dart';
import 'package:xml/xml.dart';

import '../../../support/docx_builder.dart';
import '../../../support/in_memory_book_content_store.dart';

void main() {
  const parser = DocxParser();
  late InMemoryBookContentStore store;
  late BookFiles bookFiles;

  setUp(() {
    store = InMemoryBookContentStore();
    bookFiles = BookFiles(store, 'field-notes');
  });

  Future<BookMetadata> parse(DocxBuilder document) =>
      parser.parse(document.build(), bookFiles);

  Future<EpubManifest> manifest() => EpubManifest.load(bookFiles);

  Future<String> chapter(int chapterIndex) async {
    final EpubManifest bookManifest = await manifest();
    final Uint8List? chapterBytes = await bookFiles.read(
      'content/${bookManifest.chapterPaths[chapterIndex]}',
    );
    return utf8.decode(chapterBytes!);
  }

  Future<XmlDocument> chapterDocument(int chapterIndex) async =>
      XmlDocument.parse(await chapter(chapterIndex));

  test(
    'makes a chapter of each Heading 1 and lists them as contents',
    () async {
      await parse(
        DocxBuilder(
          body: [
            DocxBuilder.paragraph('A short foreword.'),
            DocxBuilder.heading(1, 'Spring'),
            DocxBuilder.paragraph('Snow melts.'),
            DocxBuilder.heading(2, 'Early spring'),
            DocxBuilder.paragraph('Buds open.'),
            DocxBuilder.paragraph('Summer', style: 'PartHeading'),
            DocxBuilder.paragraph('Long days.'),
          ],
        ),
      );

      final EpubManifest bookManifest = await manifest();
      expect(bookManifest.chapterPaths, [
        'chapter-001.xhtml',
        'chapter-002.xhtml',
      ]);
      expect(bookManifest.chapterSizes, everyElement(isPositive));
      expect(
        bookManifest.tableOfContents.map(
          (entry) => (entry.title, entry.chapterIndex),
        ),
        [('Spring', 0), ('Summer', 1)],
      );
      final String firstChapter = await chapter(0);
      expect(firstChapter, contains('<p>A short foreword.</p>'));
      expect(firstChapter, contains('<h1>Spring</h1>'));
      expect(firstChapter, contains('<h2>Early spring</h2>'));
      expect(await chapter(1), contains('<h1>Summer</h1>'));
    },
  );

  test('writes chapters as well-formed XHTML', () async {
    await parse(
      DocxBuilder(body: [DocxBuilder.paragraph('Fish & chips <hot>')]),
    );

    final XmlDocument document = await chapterDocument(0);
    expect(
      document.rootElement.getAttribute('xmlns'),
      'http://www.w3.org/1999/xhtml',
    );
    expect(document.rootElement.innerText, contains('Fish & chips <hot>'));
  });

  test('splits at the Title style when there is no Heading 1', () async {
    await parse(
      DocxBuilder(
        body: [
          DocxBuilder.paragraph('First essay', style: 'Title'),
          DocxBuilder.heading(2, 'A part'),
          DocxBuilder.paragraph('Text.'),
          DocxBuilder.paragraph('Second essay', style: 'Title'),
          DocxBuilder.paragraph('More text.'),
        ],
      ),
    );

    expect((await manifest()).tableOfContents.map((entry) => entry.title), [
      'First essay',
      'Second essay',
    ]);
  });

  test('falls back to Heading 2', () async {
    await parse(
      DocxBuilder(
        body: [
          DocxBuilder.heading(2, 'One'),
          DocxBuilder.paragraph('Text.'),
          DocxBuilder.heading(2, 'Two'),
          DocxBuilder.paragraph('Text.'),
        ],
      ),
    );

    expect((await manifest()).chapterPaths, hasLength(2));
  });

  test(
    'splits a document without headings by length at a paragraph end',
    () async {
      const int paragraphWords = 1000;
      await parse(
        DocxBuilder(
          body: [
            for (int paragraphIndex = 0; paragraphIndex < 7; paragraphIndex++)
              DocxBuilder.paragraph(DocxBuilder.wordsOf(paragraphWords)),
          ],
        ),
      );

      final EpubManifest bookManifest = await manifest();
      expect(
        bookManifest.chapterPaths,
        hasLength(
          (7 * paragraphWords / DocxChapterSplitter.wordsPerUntitledChapter)
              .ceil(),
        ),
      );
      expect(bookManifest.tableOfContents, isEmpty);
    },
  );

  test('keeps bold, italic, underline, strike and superscript', () async {
    await parse(
      DocxBuilder(
        body: [
          DocxBuilder.paragraphOfRuns([
            DocxBuilder.run('bold', runProperties: '<w:b/>'),
            DocxBuilder.run('not bold', runProperties: '<w:b w:val="0"/>'),
            DocxBuilder.run('italic', runProperties: '<w:i/>'),
            DocxBuilder.run(
              'underlined',
              runProperties: '<w:u w:val="single"/>',
            ),
            DocxBuilder.run('struck', runProperties: '<w:strike/>'),
            DocxBuilder.run(
              'raised',
              runProperties: '<w:vertAlign w:val="superscript"/>',
            ),
            DocxBuilder.run(
              'strong style',
              runProperties: '<w:rStyle w:val="Strong"/>',
            ),
          ]),
        ],
      ),
    );

    final String firstChapter = await chapter(0);
    expect(firstChapter, contains('<strong>bold</strong>'));
    expect(firstChapter, contains('not bold'));
    expect(firstChapter, isNot(contains('<strong>not bold')));
    expect(firstChapter, contains('<em>italic</em>'));
    expect(firstChapter, contains('<u>underlined</u>'));
    expect(firstChapter, contains('<s>struck</s>'));
    expect(firstChapter, contains('<sup>raised</sup>'));
    expect(firstChapter, contains('<strong>strong style</strong>'));
  });

  test(
    'groups list paragraphs into nested bullet and numbered lists',
    () async {
      await parse(
        DocxBuilder(
          body: [
            DocxBuilder.listItem('Apples', listId: DocxBuilder.bulletListId),
            DocxBuilder.listItem(
              'Green',
              listId: DocxBuilder.bulletListId,
              level: 1,
            ),
            DocxBuilder.listItem('Pears', listId: DocxBuilder.bulletListId),
            DocxBuilder.paragraph('Then the steps.'),
            DocxBuilder.listItem('Wash', listId: DocxBuilder.numberedListId),
            DocxBuilder.listItem('Cut', listId: DocxBuilder.numberedListId),
          ],
        ),
      );

      final String firstChapter = await chapter(0);
      expect(
        firstChapter,
        contains(
          '<ul><li>Apples<ul><li>Green</li></ul></li><li>Pears</li></ul>'
          '<p>Then the steps.</p>'
          '<ol><li>Wash</li><li>Cut</li></ol>',
        ),
      );
    },
  );

  test('keeps a table with merged cells', () async {
    await parse(
      DocxBuilder(
        body: [
          DocxBuilder.table([
            ['Totals'],
            ['Week', 'Pages'],
          ], spanOfFirstCell: 2),
        ],
      ),
    );

    expect(
      await chapter(0),
      contains(
        '<table><tr><td colspan="2"><p>Totals</p></td></tr>'
        '<tr><td><p>Week</p></td><td><p>Pages</p></td></tr></table>',
      ),
    );
  });

  test('copies images into the book and uses a leading one as the cover', () async {
    final BookMetadata metadata = await parse(
      DocxBuilder(
        body: [
          '<w:p>${DocxBuilder.image('rIdCover', description: 'A pond')}</w:p>',
          DocxBuilder.paragraph('Walden pond.'),
        ],
        internalTargets: {'rIdCover': 'media/pond picture.png'},
        media: {'word/media/pond picture.png': DocxBuilder.pngBytes},
      ),
    );

    expect(metadata.coverPath, 'content/media/pond-picture.png');
    expect(
      await bookFiles.read('content/media/pond-picture.png'),
      DocxBuilder.pngBytes,
    );
    expect(
      await chapter(0),
      contains('<img src="media/pond-picture.png" alt="A pond"/>'),
    );
  });

  test('has no cover when the first image comes after text', () async {
    final BookMetadata metadata = await parse(
      DocxBuilder(
        body: [
          DocxBuilder.paragraph('Text first.'),
          '<w:p>${DocxBuilder.image('rIdPicture')}</w:p>',
        ],
        internalTargets: {'rIdPicture': 'media/picture.png'},
        media: {'word/media/picture.png': DocxBuilder.pngBytes},
      ),
    );

    expect(metadata.coverPath, isNull);
    expect(await chapter(0), contains('<img src="media/picture.png"'));
  });

  test('numbers footnotes and adds them at the end of the chapter', () async {
    await parse(
      DocxBuilder(
        body: [
          DocxBuilder.paragraphOfRuns([
            DocxBuilder.run('A claim'),
            DocxBuilder.footnoteReference(1),
            DocxBuilder.run('.'),
          ]),
        ],
        footnotes: const ['The source.'],
      ),
    );

    final String firstChapter = await chapter(0);
    expect(firstChapter, contains('<p>A claim<sup>1</sup>.</p>'));
    expect(
      firstChapter,
      contains('<section class="notes"><p><sup>1</sup> The source.</p>'),
    );
  });

  test('keeps external links', () async {
    await parse(
      DocxBuilder(
        body: [
          '<w:p>${DocxBuilder.hyperlink('rIdLink', 'Project Gutenberg')}</w:p>',
        ],
        externalLinks: {'rIdLink': 'https://www.gutenberg.org/'},
      ),
    );

    expect(
      await chapter(0),
      contains('<a href="https://www.gutenberg.org/">Project Gutenberg</a>'),
    );
  });

  test('leaves out empty paragraphs and page breaks', () async {
    await parse(
      DocxBuilder(
        body: [
          DocxBuilder.paragraph('Before.'),
          '<w:p/>',
          '<w:p><w:r><w:br w:type="page"/></w:r></w:p>',
          DocxBuilder.paragraph('After.'),
        ],
      ),
    );

    expect(await chapter(0), contains('<p>Before.</p><p>After.</p>'));
  });

  test('knows headings by their style id when styles are missing', () async {
    await parse(
      DocxBuilder(
        hasStyles: false,
        body: [
          DocxBuilder.heading(1, 'One'),
          DocxBuilder.paragraph('Text.'),
          DocxBuilder.heading(1, 'Two'),
        ],
      ),
    );

    expect((await manifest()).tableOfContents, hasLength(2));
  });

  test('reads the title and author', () async {
    final BookMetadata metadata = await parse(
      DocxBuilder(body: [DocxBuilder.paragraph('Text.')]),
    );

    expect(metadata.title, 'Field Notes');
    expect(metadata.author, 'Ada Lovelace');
  });

  test('leaves the title and author out when the document has none', () async {
    final BookMetadata metadata = await parse(
      DocxBuilder(
        title: null,
        author: null,
        body: [DocxBuilder.paragraph('Text.')],
      ),
    );

    expect(metadata.title, isNull);
    expect(metadata.author, isNull);
  });

  test('rejects a document without text', () async {
    await expectLater(
      parse(const DocxBuilder(body: ['<w:p/>'])),
      throwsFormatException,
    );
  });

  test('rejects a damaged zip', () async {
    final Uint8List documentBytes = DocxBuilder(
      body: [DocxBuilder.paragraph('Text.')],
    ).build();

    await expectLater(
      parser.parse(
        Uint8List.sublistView(documentBytes, 0, documentBytes.length ~/ 2),
        bookFiles,
      ),
      throwsFormatException,
    );
  });
}
