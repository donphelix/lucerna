import 'dart:async';

import 'package:lucerna/core/book_server/book_content_server.dart';

class FakeBookContentServer implements BookContentServer {
  final portChangeController = StreamController<void>.broadcast();

  @override
  Uri get origin => Uri.parse('http://127.0.0.1:8080');

  @override
  Uri bookUri(String bookId) => origin.replace(path: '/$bookId/');

  @override
  Stream<void> get portChanges => portChangeController.stream;
}
