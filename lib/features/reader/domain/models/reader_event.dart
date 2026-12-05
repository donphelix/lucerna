import 'package:lucerna/formats/models/locator.dart';

sealed class ReaderEvent {
  const ReaderEvent(this.bookId);

  final String bookId;
}

final class BookOpened extends ReaderEvent {
  const BookOpened(super.bookId);
}

final class PositionChanged extends ReaderEvent {
  PositionChanged(this.locator, {this.isJump = false}) : super(locator.bookId);

  final Locator locator;
  final bool isJump;
}

final class BookClosed extends ReaderEvent {
  const BookClosed(super.bookId);
}
