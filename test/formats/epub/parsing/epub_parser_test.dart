import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/formats/epub/epub_format.dart';
import 'package:lucerna/formats/epub/parsing/epub_manifest.dart';
import 'package:lucerna/formats/epub/parsing/epub_parser.dart';
import 'package:path/path.dart' as path;

import '../../../support/epub_builder.dart';
import '../../../support/fake_book_content_server.dart';
import '../../../support/recording_book_storage.dart';

void main() {
  const parser = EpubParser();
  late Directory sandboxDirectory;
  late Directory bookDirectory;

  setUp(() async {
    sandboxDirectory = await Directory.systemTemp.createTemp('lucerna_parser_');
    bookDirectory = await Directory(path.join(sandboxDirectory.path, 'book'))
        .create();
  });

  tearDown(() => sandboxDirectory.delete(recursive: true));

  Future<EpubManifest> parsedManifest() => EpubManifest.load(bookDirectory);

  group('EPUB 3', () {
    test('reads the title, author and cover', () async {
      final metadata = await parser.parse(
        const EpubBuilder().build(),
        bookDirectory,
      );

      expect(metadata.title, 'Walden');
      expect(metadata.author, 'Henry David Thoreau');
      expect(
        await File(metadata.coverPath!).readAsBytes(),
        EpubBuilder.coverBytes,
      );
      expect(path.isWithin(bookDirectory.path, metadata.coverPath!), isTrue);
    });

    test('saves the chapters, their sizes and the table of contents', () async {
      await parser.parse(const EpubBuilder().build(), bookDirectory);
      final manifest = await parsedManifest();

      expect(manifest.chapterPaths, [
        'OEBPS/chapter%20one.xhtml',
        'OEBPS/chapter-two.xhtml',
      ]);
      expect(manifest.chapterSizes, everyElement(isPositive));
      expect(
        manifest.tableOfContents.map(
          (entry) => (entry.title, entry.chapterIndex),
        ),
        [(EpubBuilder.chapterTitle(0), 0), (EpubBuilder.chapterTitle(1), 1)],
      );
    });
  });

  group('EPUB 2', () {
    test('reads the cover from the cover meta and the table of contents from the NCX', () async {
      final metadata = await parser.parse(
        const EpubBuilder(version: EpubVersion.two).build(),
        bookDirectory,
      );
      final manifest = await parsedManifest();

      expect(metadata.coverPath, isNotNull);
      expect(manifest.tableOfContents, hasLength(2));
      expect(manifest.tableOfContents.last.chapterIndex, 1);
    });
  });

  test('handles a package document at the root of the archive', () async {
    await parser.parse(
      const EpubBuilder(packageDirectory: '').build(),
      bookDirectory,
    );
    final manifest = await parsedManifest();

    expect(manifest.chapterPaths.first, 'chapter%20one.xhtml');
    expect(manifest.tableOfContents, hasLength(2));
  });

  test('leaves out what the book does not have', () async {
    final metadata = await parser.parse(
      const EpubBuilder(
        title: null,
        author: null,
        hasCover: false,
        hasTableOfContents: false,
      ).build(),
      bookDirectory,
    );

    expect(metadata.title, isNull);
    expect(metadata.author, isNull);
    expect(metadata.coverPath, isNull);
    expect((await parsedManifest()).tableOfContents, isEmpty);
  });

  test('still imports a book whose table of contents is broken', () async {
    await parser.parse(
      const EpubBuilder(hasBrokenTableOfContents: true).build(),
      bookDirectory,
    );

    final manifest = await parsedManifest();
    expect(manifest.chapterPaths, hasLength(2));
    expect(manifest.tableOfContents, isEmpty);
  });

  test('never writes archive entries outside the book folder', () async {
    await parser.parse(
      const EpubBuilder(extraEntries: {'../../escaped.txt': 'gotcha'}).build(),
      bookDirectory,
    );

    expect(
      File(path.join(sandboxDirectory.path, 'escaped.txt')).existsSync(),
      isFalse,
    );
    expect(
      File(path.join(bookDirectory.path, 'escaped.txt')).existsSync(),
      isFalse,
    );
  });

  test('rejects a book without chapters', () async {
    await expectLater(
      parser.parse(
        const EpubBuilder(chapterFileNames: []).build(),
        bookDirectory,
      ),
      throwsFormatException,
    );
  });

  test('rejects a book without a container', () async {
    final epubBytes = const EpubBuilder().build();
    final truncatedBytes = Uint8List.sublistView(
      epubBytes,
      0,
      epubBytes.length ~/ 3,
    );

    await expectLater(
      parser.parse(truncatedBytes, bookDirectory),
      throwsA(isA<Exception>()),
    );
  });

  test('rejects bytes that are not a zip archive', () async {
    await expectLater(
      parser.parse(Uint8List.fromList(List.filled(64, 7)), bookDirectory),
      throwsFormatException,
    );
  });

  test(
    'turns an SVG cover with an embedded picture into an image file',
    () async {
      final fileBytes = await File(
        'test/fixtures/books/'
        'robert-louis-stevenson_the-strange-case-of-dr-jekyll-and-mr-hyde_advanced.epub',
      ).readAsBytes();

      final metadata = await parser.parse(fileBytes, bookDirectory);

      final coverBytes = await File(metadata.coverPath!).readAsBytes();
      const jpegStart = [0xFF, 0xD8];
      expect(coverBytes.take(jpegStart.length), jpegStart);
      expect(path.isWithin(bookDirectory.path, metadata.coverPath!), isTrue);
    },
  );

  group('real books in test/fixtures/books', () {
    final fixtureFiles = Directory('test/fixtures/books')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.epub'))
        .toList();

    for (final fixtureFile in fixtureFiles) {
      test(path.basename(fixtureFile.path), () async {
        final fileBytes = await fixtureFile.readAsBytes();

        expect(
          EpubFormat(
            RecordingBookStorage(),
            FakeBookContentServer(),
          ).canOpen(fileBytes),
          isTrue,
        );
        final metadata = await parser.parse(fileBytes, bookDirectory);
        final manifest = await parsedManifest();

        expect(metadata.title, isNotEmpty);
        expect(
          path.extension(metadata.coverPath!),
          isIn(['.jpg', '.jpeg', '.png']),
        );
        expect(File(metadata.coverPath!).lengthSync(), isPositive);
        expect(manifest.chapterPaths, isNotEmpty);
        expect(manifest.chapterSizes, hasLength(manifest.chapterPaths.length));
        expect(manifest.tableOfContents, isNotEmpty);
        for (final chapterPath in manifest.chapterPaths) {
          final chapterFile = File(
            path.join(
              bookDirectory.path,
              EpubManifest.contentFolderName,
              Uri.decodeFull(chapterPath),
            ),
          );
          expect(chapterFile.existsSync(), isTrue, reason: chapterPath);
        }
      });
    }
  });
}
