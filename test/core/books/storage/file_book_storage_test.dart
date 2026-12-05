import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/storage/file_book_storage.dart';
import 'package:path/path.dart' as path;

void main() {
  late Directory booksDirectory;
  late FileBookStorage storage;

  setUp(() async {
    booksDirectory = await Directory.systemTemp.createTemp('lucerna_books_');
    storage = FileBookStorage(booksDirectory);
  });

  tearDown(() => booksDirectory.delete(recursive: true));

  test('creates a folder for each book inside the books directory', () async {
    final bookDirectory = await storage.createBookDirectory('walden');

    expect(await bookDirectory.exists(), isTrue);
    expect(bookDirectory.path, path.join(booksDirectory.path, 'walden'));
  });

  test('deletes a book folder with everything in it', () async {
    final bookDirectory = await storage.createBookDirectory('walden');
    await File(path.join(bookDirectory.path, 'chapter.xhtml'))
        .writeAsString('<p/>');

    await storage.deleteBookDirectory('walden');

    expect(await bookDirectory.exists(), isFalse);
  });

  test('ignores deleting a book folder that does not exist', () async {
    await expectLater(storage.deleteBookDirectory('missing'), completes);
  });
}
