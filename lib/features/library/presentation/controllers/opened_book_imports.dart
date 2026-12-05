import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lucerna/features/library/domain/models/book_import_result.dart';
import 'package:lucerna/features/library/library_providers.dart';
import 'package:lucerna/features/library/presentation/controllers/library_controller.dart';

final openedBookImportsProvider = StreamProvider<BookImportResult>(
  (ref) => ref
      .watch(openedBookSourceProvider)
      .openedBooks
      .asyncMap(
        (openedBook) =>
            ref.read(libraryControllerProvider.notifier).importFile(openedBook),
      ),
  retry: _neverRetryAFailedImport,
);

Duration? _neverRetryAFailedImport(int retryCount, Object importFailure) =>
    null;
