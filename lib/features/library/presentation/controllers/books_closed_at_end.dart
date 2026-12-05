import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/library/library_providers.dart';
import 'package:lucerna/features/library/presentation/controllers/library_controller.dart';
import 'package:lucerna/features/reader/reader_providers.dart';

final booksClosedAtEndProvider = StreamProvider<Book>(
  (ref) => ref
      .watch(progressSaverProvider)
      .bookIdsSavedOnClose
      .asyncMap(ref.read(bookRepositoryProvider).findById)
      .where((closedBook) => closedBook?.hasReachedEnd ?? false)
      .cast<Book>()
      .asyncMap(
        (closedBook) => ref
            .read(libraryControllerProvider.notifier)
            .recordReadThrough(closedBook),
      ),
  retry: _neverRetryACheckThatFailed,
);

Duration? _neverRetryACheckThatFailed(int retryCount, Object checkFailure) =>
    null;
