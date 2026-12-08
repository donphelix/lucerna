import 'dart:io';

import 'package:lucerna/core/device/app_folders.dart';

class PendingRestore {
  const PendingRestore(this._folders);

  final AppFolders _folders;

  AppFolders get _restored => _folders.inside(_folders.pendingRestore);

  AppFolders get _replaced => _folders.inside(_folders.replacedByRestore);

  Future<bool> apply() async {
    if (!await _folders.pendingRestore.exists()) {
      return false;
    }
    await _deleteIfPresent(_folders.replacedByRestore);
    await _folders.replacedByRestore.create(recursive: true);
    await _moveLibrary(from: _folders, to: _replaced);
    await _moveLibrary(from: _restored, to: _folders);
    await _deleteIfPresent(_folders.pendingRestore);

    return true;
  }

  Future<void> undo() async {
    for (final FileSystemEntity entity in _libraryOf(_folders)) {
      await _deleteIfPresent(entity);
    }
    await _moveLibrary(from: _replaced, to: _folders);
    await _deleteIfPresent(_folders.replacedByRestore);
  }

  Future<void> discardReplaced() =>
      _deleteIfPresent(_folders.replacedByRestore);

  static List<FileSystemEntity> _libraryOf(AppFolders folders) => [
    folders.database,
    ...folders.databaseCompanions,
    folders.books,
    folders.rewardSong,
  ];

  static Future<void> _moveLibrary({
    required AppFolders from,
    required AppFolders to,
  }) async {
    final List<FileSystemEntity> sources = _libraryOf(from);
    final List<FileSystemEntity> destinations = _libraryOf(to);
    for (int index = 0; index < sources.length; index++) {
      if (await sources[index].exists()) {
        await sources[index].rename(destinations[index].path);
      }
    }
  }

  static Future<void> _deleteIfPresent(FileSystemEntity entity) async {
    if (await entity.exists()) {
      await entity.delete(recursive: true);
    }
  }
}
