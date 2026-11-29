import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'providers.dart';
import 'services/app_database.dart';
import 'services/book_server.dart';
import 'services/file_book_storage.dart';
import 'services/reader_assets.dart';
import 'views/lucerna_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
      ],
      child: const LucernaApp(),
    ),
  );
}
