import 'package:flutter/widgets.dart';

import 'package:lucerna/core/books/book.dart';
import 'package:lucerna/formats/locator.dart';

abstract interface class ReaderAdapter {
  Future<void> open(Book book, {Locator? startAt});

  Future<void> nextPage();

  Future<void> previousPage();

  Stream<Locator> get positionChanges;

  Widget buildView();

  Future<void> close();
}
