import 'package:lucerna/features/library/domain/picked_file.dart';

abstract interface class OpenedBookSource {
  Stream<PickedFile> get openedBooks;
}
