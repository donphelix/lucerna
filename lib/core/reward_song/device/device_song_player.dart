import 'package:just_audio/just_audio.dart';

import 'package:lucerna/core/reward_song/interfaces/song_player.dart';

class DeviceSongPlayer implements SongPlayer {
  DeviceSongPlayer([AudioPlayer? audioPlayer])
    : _audioPlayer = audioPlayer ?? AudioPlayer();

  final AudioPlayer _audioPlayer;

  @override
  Stream<bool> get isPlayingChanges =>
      _audioPlayer.playerStateStream.map(_isPlaying).distinct();

  @override
  Future<void> play(String filePath) async {
    await _audioPlayer.setFilePath(filePath);
    await _audioPlayer.play();
  }

  @override
  Future<void> stop() => _audioPlayer.stop();

  Future<void> dispose() => _audioPlayer.dispose();

  static bool _isPlaying(PlayerState playerState) =>
      playerState.playing &&
      playerState.processingState != ProcessingState.completed &&
      playerState.processingState != ProcessingState.idle;
}
