import 'package:lucerna/formats/locator.dart';

sealed class ReaderEvent {
  const ReaderEvent(this.bookId);

  final String bookId;
}

final class BookOpened extends ReaderEvent {
  const BookOpened(super.bookId);
}

final class PositionChanged extends ReaderEvent {
  PositionChanged(this.locator) : super(locator.bookId);

  final Locator locator;
}

final class BookClosed extends ReaderEvent {
  const BookClosed(super.bookId);
}
