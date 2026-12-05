import 'package:lucerna/core/books/models/book.dart';

abstract final class CurrentBook {
  static Book? among(List<Book> booksMostRecentFirst) => booksMostRecentFirst
      .where((book) => book.isInProgress && !book.isSetAside)
      .firstOrNull;
}
