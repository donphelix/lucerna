import 'package:lucerna/features/reader/domain/interfaces/progress_repository.dart';
import 'package:lucerna/formats/models/locator.dart';

class InMemoryProgressRepository implements ProgressRepository {
  InMemoryProgressRepository([Iterable<Locator> savedLocators = const []])
    : locatorsByBookId = {
        for (final locator in savedLocators) locator.bookId: locator,
      };

  final Map<String, Locator> locatorsByBookId;
  final savedLocators = <Locator>[];

  @override
  Future<Locator?> findByBookId(String bookId) async =>
      locatorsByBookId[bookId];

  @override
  Future<void> save(Locator locator) async {
    savedLocators.add(locator);
    locatorsByBookId[locator.bookId] = locator;
  }
}
