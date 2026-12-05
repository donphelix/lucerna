import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/reward_song/models/reward_song.dart';
import 'package:lucerna/features/settings/settings_providers.dart';

final rewardSongControllerProvider =
    AsyncNotifierProvider.autoDispose<RewardSongController, RewardSong?>(
      RewardSongController.new,
    );

class RewardSongController extends AsyncNotifier<RewardSong?> {
  @override
  Future<RewardSong?> build() => ref.read(rewardSongLibraryProvider).current();

  Future<void> chooseSong() async {
    final pickedSong = await ref.read(songFilePickerProvider).pickSong();
    if (pickedSong == null) {
      return;
    }
    final rewardSong = await ref
        .read(rewardSongLibraryProvider)
        .replace(fileName: pickedSong.fileName, bytes: pickedSong.bytes);
    state = AsyncData(rewardSong);
  }

  Future<void> removeSong() async {
    await ref.read(rewardSongLibraryProvider).remove();
    state = const AsyncData(null);
  }
}
