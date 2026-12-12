import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/device/file_book_content_store.dart';
import 'package:lucerna/features/library/data/services/book_importer.dart';
import 'package:lucerna/features/library/domain/exceptions/book_import_exception.dart';
import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/formats/docx/docx_format.dart';
import 'package:lucerna/formats/epub/epub_format.dart';
import 'package:lucerna/formats/epub/parsing/epub_manifest.dart';
import 'package:lucerna/formats/format_registry.dart';

import '../../../../support/docx_builder.dart';
import '../../../../support/epub_builder.dart';
import '../../../../support/fake_book_content_server.dart';
import '../../../../support/in_memory_book_repository.dart';

void main() {
  final importedAt = DateTime(2026, 11, 29, 9);
  late Directory booksDirectory;
  late InMemoryBookRepository books;
  late FileBookContentStore store;
  late BookImporter importer;

  setUp(() async {
    booksDirectory = await Directory.systemTemp.createTemp('lucerna_import_');
    books = InMemoryBookRepository();
    store = FileBookContentStore(booksDirectory);
    importer = BookImporter(
      FormatRegistry([
        EpubFormat(store, FakeBookContentServer()),
        DocxFormat(store, FakeBookContentServer()),
      ]),
      store,
      books,
      clock: () => importedAt,
    );
  });

  tearDown(() => booksDirectory.delete(recursive: true));

  List<FileSystemEntity> bookFolders() => booksDirectory.listSync();

  test(
    'imports an EPUB into its own folder named by its content hash',
    () async {
      final importResult = await importer.importBook(
        const EpubBuilder().build(),
        fileName: 'walden.epub',
      );

      expect(importResult.wasAlreadyInLibrary, isFalse);
      expect(importResult.book.title, 'Walden');
      expect(importResult.book.formatId, EpubFormat.id);
      expect(importResult.book.addedAt, importedAt);
      expect(importResult.book.id, hasLength(64));
      expect(await books.findById(importResult.book.id), isNotNull);
      expect(bookFolders().single.path, endsWith(importResult.book.id));
    },
  );

  test('imports a Word document with its contents', () async {
    final importResult = await importer.importBook(
      DocxBuilder(
        body: [
          DocxBuilder.heading(1, 'Spring'),
          DocxBuilder.paragraph('Snow melts.'),
          DocxBuilder.heading(1, 'Summer'),
          DocxBuilder.paragraph('Long days.'),
        ],
      ).build(),
      fileName: 'field notes.docx',
    );

    expect(importResult.book.formatId, DocxFormat.id);
    expect(importResult.book.title, 'Field Notes');
    final EpubManifest manifest = await EpubManifest.load(
      BookFiles(store, importResult.book.id),
    );
    expect(manifest.tableOfContents.map((entry) => entry.title), [
      'Spring',
      'Summer',
    ]);
  });

  test('falls back to the file name and an unknown author', () async {
    final importResult = await importer.importBook(
      const EpubBuilder(title: null, author: null).build(),
      fileName: 'field notes.epub',
    );

    expect(importResult.book.title, 'field notes');
    expect(importResult.book.author, BookImporter.unknownAuthor);
  });

  test('does not duplicate a book imported twice', () async {
    final epubBytes = const EpubBuilder().build();
    final firstImport = await importer.importBook(
      epubBytes,
      fileName: 'walden.epub',
    );

    final secondImport = await importer.importBook(
      epubBytes,
      fileName: 'copy of walden.epub',
    );

    expect(secondImport.wasAlreadyInLibrary, isTrue);
    expect(secondImport.book.id, firstImport.book.id);
    expect(books.addCount, 1);
    expect(bookFolders(), hasLength(1));
  });

  test(
    'does not add another edition of a book already in the library',
    () async {
      final firstImport = await importer.importBook(
        const EpubBuilder().build(),
        fileName: 'walden.epub',
      );

      final otherEdition = await importer.importBook(
        const EpubBuilder(
          version: EpubVersion.two,
          title: ' walden ',
          author: 'HENRY DAVID THOREAU',
        ).build(),
        fileName: 'walden-advanced.epub',
      );

      expect(otherEdition.wasAlreadyInLibrary, isTrue);
      expect(otherEdition.book.id, firstImport.book.id);
      expect(books.addCount, 1);
      expect(bookFolders(), hasLength(1));
    },
  );

  test('adds a different book by the same author', () async {
    await importer.importBook(
      const EpubBuilder().build(),
      fileName: 'walden.epub',
    );

    final otherBook = await importer.importBook(
      const EpubBuilder(title: 'Civil Disobedience').build(),
      fileName: 'civil-disobedience.epub',
    );

    expect(otherBook.wasAlreadyInLibrary, isFalse);
    expect(books.addCount, 2);
  });

  test(
    'imports the same file only once when both imports start together',
    () async {
      final epubBytes = const EpubBuilder().build();

      final importResults = await Future.wait([
        importer.importBook(epubBytes, fileName: 'walden.epub'),
        importer.importBook(epubBytes, fileName: 'walden.epub'),
      ]);

      expect(
        importResults.map((importResult) => importResult.wasAlreadyInLibrary),
        [false, true],
      );
      expect(books.addCount, 1);
      expect(bookFolders(), hasLength(1));
    },
  );

  test('rejects an unsupported file without creating a folder', () async {
    await expectLater(
      importer.importBook(
        Uint8List.fromList('plain text'.codeUnits),
        fileName: 'notes.txt',
      ),
      throwsA(
        isA<BookImportException>().having(
          (importFailure) => importFailure.message,
          'message',
          const BookImportException.unsupportedFormat().message,
        ),
      ),
    );
    expect(bookFolders(), isEmpty);
  });

  test('asks for an old Word document to be saved as .docx or PDF', () async {
    await expectLater(
      importer.importBook(
        Uint8List.fromList([0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1, 0]),
        fileName: 'letter.doc',
      ),
      throwsA(
        isA<BookImportException>().having(
          (importFailure) => importFailure.message,
          'message',
          const BookImportException.oldWordDocument().message,
        ),
      ),
    );
    expect(bookFolders(), isEmpty);
  });

  test('rejects a broken EPUB and leaves no files behind', () async {
    await expectLater(
      importer.importBook(
        const EpubBuilder(chapterFileNames: []).build(),
        fileName: 'broken.epub',
      ),
      throwsA(
        isA<BookImportException>().having(
          (importFailure) => importFailure.message,
          'message',
          const BookImportException.damagedFile().message,
        ),
      ),
    );
    expect(bookFolders(), isEmpty);
    expect(await books.getAll(), isEmpty);
  });

  test('keeps importing after a failed import', () async {
    final failedImport = importer.importBook(
      const EpubBuilder(chapterFileNames: []).build(),
      fileName: 'broken.epub',
    );
    final laterImport = importer.importBook(
      const EpubBuilder().build(),
      fileName: 'walden.epub',
    );

    await expectLater(failedImport, throwsA(isA<BookImportException>()));
    expect((await laterImport).book.title, 'Walden');
  });
}
