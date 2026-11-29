import '../interfaces/has_table_of_contents.dart';
import '../interfaces/reader_adapter.dart';
import '../interfaces/restylable.dart';
import '../models/reader_settings.dart';
import '../models/table_of_contents_entry.dart';

class ReaderState {
  const ReaderState({
    this.adapter,
    this.settings = const ReaderSettings(),
    this.bookProgression = 0,
    this.isMenuVisible = false,
    this.openFailure,
  });

  final ReaderAdapter? adapter;
  final ReaderSettings settings;
  final double bookProgression;
  final bool isMenuVisible;
  final Object? openFailure;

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
  }) => ReaderState(
    adapter: adapter ?? this.adapter,
    settings: settings ?? this.settings,
    bookProgression: bookProgression ?? this.bookProgression,
    isMenuVisible: isMenuVisible ?? this.isMenuVisible,
    openFailure: openFailure ?? this.openFailure,
  );
}
