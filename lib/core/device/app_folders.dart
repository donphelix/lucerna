import 'dart:io';

import 'package:path/path.dart' as path;

import 'package:lucerna/core/books/device/file_book_content_store.dart';
import 'package:lucerna/core/database/app_database.dart';
import 'package:lucerna/core/reward_song/device/file_reward_song_library.dart';

class AppFolders {
  const AppFolders({required this.root, required this.temporary});

  static const pendingRestoreFolderName = 'pending_restore';
  static const replacedByRestoreFolderName = 'replaced_by_restore';
  static const _databaseCompanionSuffixes = ['-wal', '-shm', '-journal'];

  final Directory root;
  final Directory temporary;

  File get database => File(path.join(root.path, AppDatabase.fileName));

  List<File> get databaseCompanions => [
    for (final String suffix in _databaseCompanionSuffixes)
      File('${database.path}$suffix'),
  ];

  Directory get books =>
      Directory(path.join(root.path, FileBookContentStore.folderName));

  Directory get rewardSong =>
      Directory(path.join(root.path, FileRewardSongLibrary.folderName));

  Directory get pendingRestore =>
      Directory(path.join(root.path, pendingRestoreFolderName));

  Directory get replacedByRestore =>
      Directory(path.join(root.path, replacedByRestoreFolderName));

  AppFolders inside(Directory otherRoot) =>
      AppFolders(root: otherRoot, temporary: temporary);
}
