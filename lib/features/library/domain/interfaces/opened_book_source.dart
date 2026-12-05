import 'package:lucerna/features/library/domain/models/picked_file.dart';

abstract interface class OpenedBookSource {
  Stream<PickedFile> get openedBooks;
}
