import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucerna/core/book_server/book_content_server.dart';
import 'package:lucerna/core/books/interfaces/book_content_store.dart';
import 'package:lucerna/core/device/app_folders.dart';
import 'package:lucerna/core/reward_song/device/device_song_player.dart';
import 'package:lucerna/core/reward_song/interfaces/reward_song_library.dart';
import 'package:lucerna/core/reward_song/interfaces/song_player.dart';
import 'package:lucerna/core/settings/interfaces/settings_repository.dart';
import 'package:lucerna/core/settings/repositories/local_settings_repository.dart';
import 'package:sqflite/sqflite.dart';

final databaseProvider = Provider<Database>(
  (ref) => throw _MissingStartupOverrideError('databaseProvider'),
);

final appFoldersProvider = Provider<AppFolders>(
  (ref) => throw _MissingStartupOverrideError('appFoldersProvider'),
);

final bookContentStoreProvider = Provider<BookContentStore>(
  (ref) => throw _MissingStartupOverrideError('bookContentStoreProvider'),
);

final bookServerProvider = Provider<BookContentServer>(
  (ref) => throw _MissingStartupOverrideError('bookServerProvider'),
);

final rewardSongLibraryProvider = Provider<RewardSongLibrary>(
  (ref) => throw _MissingStartupOverrideError('rewardSongLibraryProvider'),
);

final songPlayerProvider = Provider<SongPlayer>((ref) {
  final songPlayer = DeviceSongPlayer();
  ref.onDispose(() => unawaited(songPlayer.dispose()));
  return songPlayer;
});

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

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

final appHiddenProvider = Provider<Stream<void>>((ref) {
  final appHiddenEvents = StreamController<void>.broadcast();
  final appLifecycleListener = AppLifecycleListener(
    onHide: () => appHiddenEvents.add(null),
  );
  ref.onDispose(() {
    appLifecycleListener.dispose();
    unawaited(appHiddenEvents.close());
  });
  return appHiddenEvents.stream;
});

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => LocalSettingsRepository(ref.watch(databaseProvider)),
);

class _MissingStartupOverrideError extends Error {
  _MissingStartupOverrideError(this.providerName);

  final String providerName;

  @override
  String toString() =>
      '$providerName is created at startup and must be overridden in main().';
}
