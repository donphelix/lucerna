import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/device/file_book_content_store.dart';
import 'package:path/path.dart' as path;

void main() {
  final Uint8List chapterBytes = Uint8List.fromList([1, 2, 3]);
  late Directory sandboxDirectory;
  late Directory booksDirectory;
  late FileBookContentStore store;

  setUp(() async {
    sandboxDirectory = await Directory.systemTemp.createTemp('lucerna_store_');
    booksDirectory = await Directory(path.join(sandboxDirectory.path, 'books'))
        .create();
    store = FileBookContentStore(booksDirectory);
  });

  tearDown(() => sandboxDirectory.delete(recursive: true));

  test('writes a file into its book folder and reads it back', () async {
    await store.write('walden', 'content/OEBPS/chapter.xhtml', chapterBytes);

    expect(
      await store.read('walden', 'content/OEBPS/chapter.xhtml'),
      chapterBytes,
    );
    expect(
      File(
        path.join(booksDirectory.path, 'walden', 'content/OEBPS/chapter.xhtml'),
      ).existsSync(),
      isTrue,
    );
  });

  test('reads nothing for a file that is not there', () async {
    expect(await store.read('walden', 'missing.xhtml'), isNull);
  });

  test('never reads or writes outside the book folder', () async {
    await File(path.join(sandboxDirectory.path, 'secret.txt'))
        .writeAsString('secret');

    expect(await store.read('walden', '../../secret.txt'), isNull);
    expect(await store.read('..', 'secret.txt'), isNull);
    await expectLater(
      store.write('walden', '../escaped.txt', chapterBytes),
      throwsA(isA<FileSystemException>()),
    );
    expect(
      File(path.join(booksDirectory.path, 'escaped.txt')).existsSync(),
      isFalse,
    );
  });

  test('deletes a book with everything in it', () async {
    await store.write('walden', 'content/chapter.xhtml', chapterBytes);

    await store.deleteBook('walden');

    expect(await store.read('walden', 'content/chapter.xhtml'), isNull);
    expect(
      Directory(path.join(booksDirectory.path, 'walden')).existsSync(),
      isFalse,
    );
  });

  test('ignores deleting a book that is not there', () async {
    await expectLater(store.deleteBook('missing'), completes);
  });
}
