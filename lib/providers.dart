import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import 'interfaces/book_storage.dart';
import 'services/book_server.dart';

final databaseProvider = Provider<Database>(
  (ref) => throw _MissingStartupOverrideError('databaseProvider'),
);

final bookStorageProvider = Provider<BookStorage>(
  (ref) => throw _MissingStartupOverrideError('bookStorageProvider'),
);

final bookServerProvider = Provider<BookServer>(
  (ref) => throw _MissingStartupOverrideError('bookServerProvider'),
);

class _MissingStartupOverrideError extends Error {
  _MissingStartupOverrideError(this.providerName);

  final String providerName;

  @override
  String toString() =>
      '$providerName is created at startup and must be overridden in main().';
}
