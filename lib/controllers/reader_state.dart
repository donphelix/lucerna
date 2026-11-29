import '../interfaces/has_table_of_contents.dart';
import '../interfaces/reader_adapter.dart';
import '../models/table_of_contents_entry.dart';

class ReaderState {
  const ReaderState({
    this.adapter,
    this.bookProgression = 0,
    this.isMenuVisible = false,
    this.openFailure,
  });

  final ReaderAdapter? adapter;
  final double bookProgression;
  final bool isMenuVisible;
  final Object? openFailure;

  bool get isOpening => adapter == null && openFailure == null;

  List<TableOfContentsEntry> get tableOfContents => switch (adapter) {
    final HasTableOfContents bookWithContents =>
      bookWithContents.tableOfContents,
    _ => const [],
  };

  ReaderState copyWith({
    ReaderAdapter? adapter,
    double? bookProgression,
    bool? isMenuVisible,
    Object? openFailure,
  }) => ReaderState(
    adapter: adapter ?? this.adapter,
    bookProgression: bookProgression ?? this.bookProgression,
    isMenuVisible: isMenuVisible ?? this.isMenuVisible,
    openFailure: openFailure ?? this.openFailure,
  );
}
