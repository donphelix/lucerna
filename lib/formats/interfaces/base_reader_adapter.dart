import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';
import 'package:lucerna/formats/models/locator.dart';

abstract class BaseReaderAdapter implements ReaderAdapter {
  final _positionChanges = StreamController<Locator>.broadcast();
  bool _isOpen = false;

  @override
  Stream<Locator> get positionChanges => _positionChanges.stream;

  @override
  Future<void> open(Book book, {Locator? startAt}) async {
    if (_isOpen || _positionChanges.isClosed) {
      throw StateError('A reader adapter opens one book, once.');
    }
    await onOpen(book, startAt);
    _isOpen = true;
  }

  @override
  Future<void> nextPage() => whenOpen(onNextPage);

  @override
  Future<void> previousPage() => whenOpen(onPreviousPage);

  @override
  Future<void> close() async {
    if (_isOpen) {
      _isOpen = false;
      await onClose();
    }
    await _positionChanges.close();
  }

  @protected
  void reportPosition(Locator locator) {
    if (!_positionChanges.isClosed) {
      _positionChanges.add(locator);
    }
  }

  @protected
  Future<void> whenOpen(Future<void> Function() action) =>
      _isOpen ? action() : Future.value();

  @protected
  Future<void> onOpen(Book book, Locator? startAt);

  @protected
  Future<void> onNextPage();

  @protected
  Future<void> onPreviousPage();

  @protected
  Future<void> onClose();
}
