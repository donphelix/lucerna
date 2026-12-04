import 'dart:typed_data';

import 'package:lucerna/core/reward_song/reward_song.dart';
import 'package:lucerna/core/reward_song/reward_song_library.dart';

class InMemoryRewardSongLibrary implements RewardSongLibrary {
  InMemoryRewardSongLibrary([this.rewardSong]);

  RewardSong? rewardSong;

  @override
  Future<RewardSong?> current() async => rewardSong;

  @override
  Future<RewardSong> replace({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final newSong = RewardSong(
      title: fileName.split('.').first,
      filePath: '/songs/$fileName',
    );
    rewardSong = newSong;
    return newSong;
  }

  @override
  Future<void> remove() async => rewardSong = null;
}
