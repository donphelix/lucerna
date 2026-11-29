import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import 'adapters/epub_format.dart';
import 'adapters/format_registry.dart';
import 'interfaces/book_content_server.dart';
import 'interfaces/book_file_picker.dart';
import 'interfaces/book_repository.dart';
import 'interfaces/book_storage.dart';
import 'interfaces/progress_repository.dart';
import 'interfaces/session_repository.dart';
import 'interfaces/settings_repository.dart';
import 'repositories/local_book_repository.dart';
import 'repositories/local_progress_repository.dart';
import 'repositories/local_session_repository.dart';
import 'repositories/local_settings_repository.dart';
import 'services/book_importer.dart';
import 'services/device_file_picker.dart';
import 'services/progress_saver.dart';
import 'services/reader_events.dart';
import 'services/session_tracker.dart';

final databaseProvider = Provider<Database>(
  (ref) => throw _MissingStartupOverrideError('databaseProvider'),
);

final bookStorageProvider = Provider<BookStorage>(
  (ref) => throw _MissingStartupOverrideError('bookStorageProvider'),
);

final bookServerProvider = Provider<BookContentServer>(
  (ref) => throw _MissingStartupOverrideError('bookServerProvider'),
);

final formatRegistryProvider = Provider<FormatRegistry>(
  (ref) => FormatRegistry([
    EpubFormat(ref.watch(bookStorageProvider), ref.watch(bookServerProvider)),
  ]),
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

final readerEventsProvider = Provider<ReaderEvents>((ref) {
  final readerEvents = ReaderEvents();
  ref.onDispose(readerEvents.dispose);
  return readerEvents;
});

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => LocalProgressRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => LocalSettingsRepository(ref.watch(databaseProvider)),
);

final progressSaverProvider = Provider<ProgressSaver>((ref) {
  final progressSaver = ProgressSaver(
    ref.watch(readerEventsProvider).stream,
    ref.watch(progressRepositoryProvider),
  );
  ref.onDispose(progressSaver.dispose);
  return progressSaver;
});

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => LocalSessionRepository(ref.watch(databaseProvider)),
);

final appShownProvider = Provider<Stream<void>>((ref) {
  final appShownEvents = StreamController<void>.broadcast();
  final appLifecycleListener = AppLifecycleListener(
    onShow: () => appShownEvents.add(null),
  );
  ref.onDispose(() {
    appLifecycleListener.dispose();
    unawaited(appShownEvents.close());
  });
  return appShownEvents.stream;
});

final sessionTrackerProvider = Provider<SessionTracker>((ref) {
  final sessionTracker = SessionTracker(
    ref.watch(readerEventsProvider).stream,
    ref.watch(sessionRepositoryProvider),
    clock: ref.watch(clockProvider),
  );
  final appLifecycleListener = AppLifecycleListener(
    onHide: sessionTracker.pause,
    onShow: sessionTracker.resume,
  );
  ref.onDispose(() {
    appLifecycleListener.dispose();
    unawaited(sessionTracker.dispose());
  });
  return sessionTracker;
});

class _MissingStartupOverrideError extends Error {
  _MissingStartupOverrideError(this.providerName);

  final String providerName;

  @override
  String toString() =>
      '$providerName is created at startup and must be overridden in main().';
}
