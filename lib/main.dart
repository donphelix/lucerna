import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:lucerna/app/lucerna_app.dart';
import 'package:lucerna/core/book_server/book_server.dart';
import 'package:lucerna/core/book_server/reader_assets.dart';
import 'package:lucerna/core/books/storage/file_book_storage.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/core/reward_song/device/file_reward_song_library.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/features/routine/routine_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final supportDirectory = await getApplicationSupportDirectory();
  final booksDirectory = await Directory(
    path.join(supportDirectory.path, FileBookStorage.folderName),
  ).create(recursive: true);
  final database = await AppDatabase.open(
    databaseFactory,
    path.join(supportDirectory.path, AppDatabase.fileName),
  );
  final bookServer = await BookServer.start(
    booksDirectory,
    await ReaderAssets.load(rootBundle),
  );

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        bookStorageProvider.overrideWithValue(FileBookStorage(booksDirectory)),
        bookServerProvider.overrideWithValue(bookServer),
        rewardSongLibraryProvider.overrideWithValue(
          FileRewardSongLibrary(
            Directory(
              path.join(
                supportDirectory.path,
                FileRewardSongLibrary.folderName,
              ),
            ),
          ),
        ),
        goalCelebrationsProvider.overrideWith(
          (ref) => ref.watch(dailyGoalWatcherProvider),
        ),
      ],
      child: const LucernaApp(),
    ),
  );
}
