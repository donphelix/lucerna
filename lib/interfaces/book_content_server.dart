abstract interface class BookContentServer {
  Uri get origin;

  Uri bookUri(String bookId);

  Stream<void> get portChanges;
}
