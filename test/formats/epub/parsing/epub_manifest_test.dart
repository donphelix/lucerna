import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/formats/epub/parsing/epub_manifest.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';

import '../../../support/in_memory_book_content_store.dart';

void main() {
  const manifest = EpubManifest(
    chapterPaths: ['one.xhtml', 'two.xhtml', 'three.xhtml'],
    chapterSizes: [100, 300, 600],
    tableOfContents: [TableOfContentsEntry(title: 'Two', chapterIndex: 1)],
  );

  test('weights book progress by chapter size', () {
    expect(manifest.bookProgressionAt(0, 0), 0);
    expect(manifest.bookProgressionAt(1, 0), 0.1);
    expect(manifest.bookProgressionAt(1, 0.5), 0.25);
    expect(manifest.bookProgressionAt(2, 1), 1);
  });

  test('knows its last chapter', () {
    expect(manifest.lastChapterIndex, 2);
  });

  test('survives saving and loading', () async {
    final BookFiles bookFiles = BookFiles(InMemoryBookContentStore(), 'walden');

    await manifest.save(bookFiles);
    final loadedManifest = await EpubManifest.load(bookFiles);

    expect(loadedManifest.chapterPaths, manifest.chapterPaths);
    expect(loadedManifest.chapterSizes, manifest.chapterSizes);
    expect(loadedManifest.tableOfContents.single.title, 'Two');
    expect(loadedManifest.tableOfContents.single.chapterIndex, 1);
  });
}
