import 'dart:async';

import 'package:lucerna/core/reward_song/interfaces/song_player.dart';

class FakeSongPlayer implements SongPlayer {
  final playedFilePaths = <String>[];
  int stopCount = 0;
  final _isPlayingChanges = StreamController<bool>.broadcast();

  @override
  Stream<bool> get isPlayingChanges => _isPlayingChanges.stream;

  @override
  Future<void> play(String filePath) async {
    playedFilePaths.add(filePath);
    _isPlayingChanges.add(true);
  }

  @override
  Future<void> stop() async {
    stopCount++;
    _isPlayingChanges.add(false);
  }
}
