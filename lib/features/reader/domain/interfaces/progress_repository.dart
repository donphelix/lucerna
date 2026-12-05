import 'package:lucerna/formats/models/locator.dart';

abstract interface class ProgressRepository {
  Future<Locator?> findByBookId(String bookId);

  Future<void> save(Locator locator);
}
