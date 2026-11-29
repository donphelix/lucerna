import 'package:flutter/widgets.dart';

import '../models/book.dart';
import '../models/locator.dart';

abstract interface class ReaderAdapter {
  Future<void> open(Book book, {Locator? startAt});

  Future<void> nextPage();

  Future<void> previousPage();

  Stream<Locator> get positionChanges;

  Widget buildView();

  Future<void> close();
}
