import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as path;

import 'package:lucerna/core/reward_song/interfaces/reward_song_library.dart';
import 'package:lucerna/core/reward_song/models/reward_song.dart';

class FileRewardSongLibrary implements RewardSongLibrary {
  const FileRewardSongLibrary(this._songDirectory);

  static const folderName = 'reward_song';

  final Directory _songDirectory;

  @override
  Future<RewardSong?> current() async {
    if (!await _songDirectory.exists()) {
      return null;
    }
    final songFiles = (await _songDirectory.list().toList()).whereType<File>();
    return songFiles.isEmpty ? null : _songIn(songFiles.first);
  }

  @override
  Future<RewardSong> replace({
    required String fileName,
    required Uint8List bytes,
  }) async {
    await remove();
    await _songDirectory.create(recursive: true);
    final songFile = File(
      path.join(_songDirectory.path, path.basename(fileName)),
    );
    await songFile.writeAsBytes(bytes, flush: true);
    return _songIn(songFile);
  }

  @override
  Future<void> remove() async {
    if (await _songDirectory.exists()) {
      await _songDirectory.delete(recursive: true);
    }
  }

  static RewardSong _songIn(File songFile) => RewardSong(
    title: path.basenameWithoutExtension(songFile.path),
    filePath: songFile.path,
  );
}
