import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/library/data/device/device_file_picker.dart';
import 'package:lucerna/features/library/data/device/platform_opened_book_source.dart';
import 'package:lucerna/features/library/data/repositories/local_book_repository.dart';
import 'package:lucerna/features/library/data/services/book_importer.dart';
import 'package:lucerna/features/library/domain/interfaces/book_file_picker.dart';
import 'package:lucerna/features/library/domain/interfaces/book_repository.dart';
import 'package:lucerna/features/library/domain/interfaces/opened_book_source.dart';
import 'package:lucerna/formats/format_providers.dart';

final bookRepositoryProvider = Provider<BookRepository>(
  (ref) => LocalBookRepository(
    ref.watch(databaseProvider),
    ref.watch(bookStorageProvider),
  ),
);

final bookFilePickerProvider = Provider<BookFilePicker>(
  (ref) => const DeviceFilePicker(),
);

final openedBookSourceProvider = Provider<OpenedBookSource>(
  (ref) => const PlatformOpenedBookSource(),
);

final bookImporterProvider = Provider<BookImporter>(
  (ref) => BookImporter(
    ref.watch(formatRegistryProvider),
    ref.watch(bookStorageProvider),
    ref.watch(bookRepositoryProvider),
  ),
);
