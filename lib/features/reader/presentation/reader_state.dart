import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/formats/chapter_page.dart';
import 'package:lucerna/formats/has_table_of_contents.dart';
import 'package:lucerna/formats/reader_adapter.dart';
import 'package:lucerna/formats/restylable.dart';
import 'package:lucerna/formats/table_of_contents_entry.dart';

class ReaderState {
  const ReaderState({
    this.adapter,
    this.settings = const ReaderSettings(),
    this.bookProgression = 0,
    this.isMenuVisible = false,
    this.openFailure,
    this.chapterPage,
  });

  final ReaderAdapter? adapter;
  final ReaderSettings settings;
  final double bookProgression;
  final bool isMenuVisible;
  final Object? openFailure;
  final ChapterPage? chapterPage;

  bool get isOpening => adapter == null && openFailure == null;

  bool get canRestyle => adapter is Restylable;

  List<TableOfContentsEntry> get tableOfContents => switch (adapter) {
    final HasTableOfContents bookWithContents =>
      bookWithContents.tableOfContents,
    _ => const [],
  };

  ReaderState copyWith({
    ReaderAdapter? adapter,
    ReaderSettings? settings,
    double? bookProgression,
    bool? isMenuVisible,
    Object? openFailure,
    ChapterPage? chapterPage,
  }) => ReaderState(
    adapter: adapter ?? this.adapter,
    settings: settings ?? this.settings,
    bookProgression: bookProgression ?? this.bookProgression,
    isMenuVisible: isMenuVisible ?? this.isMenuVisible,
    openFailure: openFailure ?? this.openFailure,
    chapterPage: chapterPage ?? this.chapterPage,
  );
}
