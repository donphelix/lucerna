import 'dart:async';

import 'package:lucerna/interfaces/has_table_of_contents.dart';
import 'package:lucerna/interfaces/reader_adapter.dart';
import 'package:lucerna/interfaces/restylable.dart';
import 'package:lucerna/models/book.dart';
import 'package:lucerna/models/locator.dart';
import 'package:lucerna/models/reader_settings.dart';
import 'package:lucerna/models/table_of_contents_entry.dart';
import 'package:material_ui/material_ui.dart';

class FakeReaderAdapter
    implements ReaderAdapter, HasTableOfContents, Restylable {
  FakeReaderAdapter({this.openFailure, this.tableOfContents = const []});

  static const pageKey = Key('fake-reader-page');

  final Exception? openFailure;
  @override
  final List<TableOfContentsEntry> tableOfContents;

  final positionController = StreamController<Locator>.broadcast();
  final calls = <String>[];
  final appliedSettings = <ReaderSettings>[];
  Book? openedBook;
  Locator? openedAt;
  bool isClosed = false;

  @override
  Future<void> open(Book book, {Locator? startAt}) async {
    calls.add('open');
    if (openFailure case final failure?) throw failure;
    openedBook = book;
    openedAt = startAt;
  }

  @override
  Future<void> nextPage() async => calls.add('next');

  @override
  Future<void> previousPage() async => calls.add('previous');

  @override
  Future<void> goToChapter(int chapterIndex) async =>
      calls.add('chapter $chapterIndex');

  @override
  Future<void> applySettings(ReaderSettings settings) async =>
      appliedSettings.add(settings);

  @override
  Stream<Locator> get positionChanges => positionController.stream;

  @override
  Widget buildView() => const SizedBox.expand(key: pageKey);

  @override
  Future<void> close() async {
    calls.add('close');
    isClosed = true;
  }
}
