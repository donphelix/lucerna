import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../interfaces/has_table_of_contents.dart';
import '../interfaces/reader_adapter.dart';
import '../models/book.dart';
import '../models/locator.dart';
import '../models/reader_event.dart';
import '../providers.dart';
import '../services/reader_events.dart';
import 'reader_state.dart';

final readerControllerProvider = NotifierProvider.autoDispose
    .family<ReaderController, ReaderState, Book>(ReaderController.new);

class ReaderController extends Notifier<ReaderState> {
  ReaderController(this.book);

  final Book book;

  late ReaderEvents _readerEvents;
  ReaderAdapter? _adapter;
  StreamSubscription<Locator>? _positionSubscription;

  @override
  ReaderState build() {
    _readerEvents = ref.read(readerEventsProvider);
    ref.onDispose(_release);
    unawaited(_open());
    return const ReaderState();
  }

  void nextPage() => unawaited(_adapter?.nextPage());

  void previousPage() => unawaited(_adapter?.previousPage());

  void toggleMenu() =>
      state = state.copyWith(isMenuVisible: !state.isMenuVisible);

  void goToChapter(int chapterIndex) {
    if (_adapter case final HasTableOfContents bookWithContents) {
      unawaited(bookWithContents.goToChapter(chapterIndex));
    }
    state = state.copyWith(isMenuVisible: false);
  }

  Future<void> _open() async {
    ReaderAdapter? openingAdapter;
    try {
      openingAdapter = ref
          .read(formatRegistryProvider)
          .byFormatId(book.formatId)
          .createAdapter();
      await openingAdapter.open(book);
    } on Exception catch (openFailure) {
      await openingAdapter?.close();
      if (ref.mounted) state = state.copyWith(openFailure: openFailure);
      return;
    }
    if (!ref.mounted) {
      await openingAdapter.close();
      return;
    }
    _adapter = openingAdapter;
    _positionSubscription = openingAdapter.positionChanges.listen(
      _onPositionChanged,
    );
    _readerEvents.emit(BookOpened(book.id));
    state = state.copyWith(adapter: openingAdapter);
  }

  void _onPositionChanged(Locator locator) {
    state = state.copyWith(bookProgression: locator.bookProgression);
    _readerEvents.emit(PositionChanged(locator));
  }

  void _release() {
    unawaited(_positionSubscription?.cancel());
    final adapter = _adapter;
    if (adapter == null) return;
    _readerEvents.emit(BookClosed(book.id));
    unawaited(adapter.close());
  }
}
