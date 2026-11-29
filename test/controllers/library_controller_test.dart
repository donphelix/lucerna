import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/controllers/library_controller.dart';
import 'package:lucerna/models/picked_file.dart';
import 'package:lucerna/providers.dart';
import 'package:lucerna/services/file_book_storage.dart';

import '../support/epub_builder.dart';
import '../support/fake_book_content_server.dart';
import '../support/fake_book_file_picker.dart';
import '../support/in_memory_book_repository.dart';

void main() {
  late Directory booksDirectory;
  late InMemoryBookRepository books;
  late FakeBookFilePicker filePicker;
  late ProviderContainer container;

  setUp(() async {
    booksDirectory = await Directory.systemTemp.createTemp('lucerna_library_');
    books = InMemoryBookRepository();
    filePicker = FakeBookFilePicker(
      PickedFile(name: 'walden.epub', bytes: const EpubBuilder().build()),
    );
    container = ProviderContainer(
      overrides: [
        bookStorageProvider.overrideWithValue(FileBookStorage(booksDirectory)),
        bookRepositoryProvider.overrideWithValue(books),
        bookFilePickerProvider.overrideWithValue(filePicker),
        bookServerProvider.overrideWithValue(FakeBookContentServer()),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await booksDirectory.delete(recursive: true);
  });

  LibraryController controller() =>
      container.read(libraryControllerProvider.notifier);

  Future<List<String>> libraryTitles() async =>
      (await container.read(libraryControllerProvider.future))
          .map((book) => book.title)
          .toList();

  test('starts with the books in the repository', () async {
    expect(await libraryTitles(), isEmpty);
  });

  test('imports a picked book and shows it in the library', () async {
    final importResult = await controller().importFromDevice();

    expect(importResult?.book.title, 'Walden');
    expect(filePicker.lastAllowedExtensions, ['epub']);
    expect(await libraryTitles(), ['Walden']);
  });

  test('does nothing when the picker is cancelled', () async {
    filePicker.fileToPick = null;

    expect(await controller().importFromDevice(), isNull);
    expect(await libraryTitles(), isEmpty);
  });

  test('removes a book and its files', () async {
    final importResult = await controller().importFromDevice();

    await controller().remove(importResult!.book);

    expect(await libraryTitles(), isEmpty);
    expect(booksDirectory.listSync(), isEmpty);
  });
}
