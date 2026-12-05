import 'package:lucerna/core/books/models/book.dart';

enum LibraryShelf {
  all('All', 'No books yet'),
  reading('Reading', 'No books in progress'),
  favourites('Favourites', 'No favourites yet. Long-press a book to add one.'),
  finished('Finished', 'No finished books yet');

  const LibraryShelf(this.label, this.emptyMessage);

  final String label;
  final String emptyMessage;

  bool holds(Book book) => switch (this) {
    LibraryShelf.all => true,
    LibraryShelf.reading => book.isInProgress,
    LibraryShelf.favourites => book.isFavourite,
    LibraryShelf.finished => book.isFinished,
  };

  bool get showsCurrentBookSeparately =>
      this == LibraryShelf.all || this == LibraryShelf.reading;
}
