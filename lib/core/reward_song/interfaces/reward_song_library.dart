import 'dart:typed_data';

import 'package:lucerna/core/reward_song/models/reward_song.dart';

abstract interface class RewardSongLibrary {
  Future<RewardSong?> current();

  Future<RewardSong> replace({
    required String fileName,
    required Uint8List bytes,
  });

  Future<void> remove();
}
