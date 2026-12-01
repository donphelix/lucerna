abstract interface class FinishedBookCounter {
  Future<int> booksFinishedSince(DateTime since);
}
