import 'dart:async';

import 'package:lucerna/features/reader/domain/interfaces/progress_repository.dart';
import 'package:lucerna/features/reader/domain/models/reader_event.dart';
import 'package:lucerna/formats/models/locator.dart';

class ProgressSaver {
  ProgressSaver(
    Stream<ReaderEvent> readerEvents,
    this._progress, {
    Stream<void> saveNowRequests = const Stream.empty(),
    this.saveDelay = defaultSaveDelay,
  }) {
    _readerEventsSubscription = readerEvents.listen(_onReaderEvent);
    _saveNowSubscription = saveNowRequests.listen(
      (_) => unawaited(_saveUnsavedLocator()),
    );
  }

  static const defaultSaveDelay = Duration(seconds: 1);

  final ProgressRepository _progress;
  final Duration saveDelay;
  final _savedOnClose = StreamController<String>.broadcast();
  late final StreamSubscription<ReaderEvent> _readerEventsSubscription;
  late final StreamSubscription<void> _saveNowSubscription;
  Timer? _delayedSave;
  Locator? _unsavedLocator;
  Future<void> _previousSave = Future.value();

  Stream<String> get bookIdsSavedOnClose => _savedOnClose.stream;

  Future<void> dispose() async {
    await _readerEventsSubscription.cancel();
    await _saveNowSubscription.cancel();
    await _saveUnsavedLocator();
    await _savedOnClose.close();
  }

  void _onReaderEvent(ReaderEvent event) {
    switch (event) {
      case PositionChanged(:final locator):
        _unsavedLocator = locator;
        _delayedSave?.cancel();
        _delayedSave = Timer(saveDelay, () => unawaited(_saveUnsavedLocator()));
      case BookClosed(:final bookId):
        unawaited(_saveAndAnnounceClosedBook(bookId));
      case BookOpened():
        break;
    }
  }

  Future<void> _saveAndAnnounceClosedBook(String bookId) async {
    await _saveUnsavedLocator();
    if (!_savedOnClose.isClosed) {
      _savedOnClose.add(bookId);
    }
  }

  Future<void> _saveUnsavedLocator() {
    _delayedSave?.cancel();
    final locator = _unsavedLocator;
    _unsavedLocator = null;
    if (locator != null) {
      _previousSave = _previousSave
          .then((_) => _progress.save(locator))
          .onError<Exception>(_retryWithTheNextPositionAfterFailedSave);
    }
    return _previousSave;
  }

  static void _retryWithTheNextPositionAfterFailedSave(
    Exception failure,
    StackTrace stackTrace,
  ) {}
}
