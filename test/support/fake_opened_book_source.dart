import 'dart:async';

import 'package:lucerna/features/library/domain/interfaces/opened_book_source.dart';
import 'package:lucerna/features/library/domain/models/picked_file.dart';

class FakeOpenedBookSource implements OpenedBookSource {
  final _openedBookStream = StreamController<PickedFile>.broadcast();

  @override
  Stream<PickedFile> get openedBooks => _openedBookStream.stream;

  void open(PickedFile bookFile) => _openedBookStream.add(bookFile);

  void failToRead(Exception readFailure) =>
      _openedBookStream.addError(readFailure);
}
