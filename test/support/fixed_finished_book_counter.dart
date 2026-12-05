import 'package:lucerna/features/routine/domain/interfaces/finished_book_counter.dart';

class FixedFinishedBookCounter implements FinishedBookCounter {
  const FixedFinishedBookCounter([this.booksFinished = 0]);

  final int booksFinished;

  @override
  Future<int> booksFinishedSince(DateTime since) async => booksFinished;
}
