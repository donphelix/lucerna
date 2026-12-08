import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:lucerna/app/lucerna_app.dart';
import 'package:lucerna/core/book_server/book_server.dart';
import 'package:lucerna/core/book_server/reader_assets.dart';
import 'package:lucerna/core/books/device/file_book_content_store.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/core/device/app_folders.dart';
import 'package:lucerna/core/reward_song/device/file_reward_song_library.dart';
import 'package:lucerna/features/backup/data/services/pending_restore.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/features/routine/routine_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final AppFolders folders = AppFolders(
    root: await getApplicationSupportDirectory(),
    temporary: await getTemporaryDirectory(),
  );
  final Database database = await _openLibrary(folders);
  await folders.books.create(recursive: true);
  final FileBookContentStore bookContentStore = FileBookContentStore(
    folders.books,
  );
  final BookServer bookServer = await BookServer.start(
    bookContentStore,
    await ReaderAssets.load(rootBundle),
  );

  runApp(
    ProviderScope(
      overrides: [
        appFoldersProvider.overrideWithValue(folders),
        databaseProvider.overrideWithValue(database),
        bookContentStoreProvider.overrideWithValue(bookContentStore),
        bookServerProvider.overrideWithValue(bookServer),
        rewardSongLibraryProvider.overrideWithValue(
          FileRewardSongLibrary(folders.rewardSong),
        ),
        goalCelebrationsProvider.overrideWith(
          (ref) => ref.watch(dailyGoalWatcherProvider),
        ),
      ],
      child: const LucernaApp(),
    ),
  );
}

Future<Database> _openLibrary(AppFolders folders) async {
  final PendingRestore pendingRestore = PendingRestore(folders);
  if (!await pendingRestore.apply()) {
    return AppDatabase.open(databaseFactory, folders.database.path);
  }
  try {
    final Database restoredDatabase = await AppDatabase.open(
      databaseFactory,
      folders.database.path,
    );
    await pendingRestore.discardReplaced();

    return restoredDatabase;
  } on Exception {
    await pendingRestore.undo();

    return AppDatabase.open(databaseFactory, folders.database.path);
  }
}
