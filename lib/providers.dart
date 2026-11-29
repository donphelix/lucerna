import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import 'adapters/epub_format.dart';
import 'adapters/format_registry.dart';
import 'interfaces/book_file_picker.dart';
import 'interfaces/book_repository.dart';
import 'interfaces/book_storage.dart';
import 'repositories/local_book_repository.dart';
import 'services/book_importer.dart';
import 'services/book_server.dart';
import 'services/device_file_picker.dart';

final databaseProvider = Provider<Database>(
  (ref) => throw _MissingStartupOverrideError('databaseProvider'),
);

final bookStorageProvider = Provider<BookStorage>(
  (ref) => throw _MissingStartupOverrideError('bookStorageProvider'),
);

final bookServerProvider = Provider<BookServer>(
  (ref) => throw _MissingStartupOverrideError('bookServerProvider'),
);

final formatRegistryProvider = Provider<FormatRegistry>(
  (ref) => const FormatRegistry([EpubFormat()]),
);

final bookRepositoryProvider = Provider<BookRepository>(
  (ref) => LocalBookRepository(
    ref.watch(databaseProvider),
    ref.watch(bookStorageProvider),
  ),
);

final bookFilePickerProvider = Provider<BookFilePicker>(
  (ref) => const DeviceFilePicker(),
);

final bookImporterProvider = Provider<BookImporter>(
  (ref) => BookImporter(
    ref.watch(formatRegistryProvider),
    ref.watch(bookStorageProvider),
    ref.watch(bookRepositoryProvider),
  ),
);

class _MissingStartupOverrideError extends Error {
  _MissingStartupOverrideError(this.providerName);

  final String providerName;

  @override
  String toString() =>
      '$providerName is created at startup and must be overridden in main().';
}
