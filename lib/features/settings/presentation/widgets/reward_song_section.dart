import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/features/settings/presentation/controllers/reward_song_controller.dart';

class RewardSongSection extends ConsumerWidget {
  const RewardSongSection({super.key});

  static const heading = 'Reward song';
  static const hint =
      'Offered when you reach your daily goal. It only plays when you '
      'tap Play.';
  static const noSongLabel = 'No song chosen';
  static const chooseLabel = 'Choose song';
  static const changeLabel = 'Change';
  static const removeLabel = 'Remove';
  static const chooseFailedMessage = 'Could not use this song.';
  static const _buttonSpacing = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final controller = ref.read(rewardSongControllerProvider.notifier);
    final rewardSong = ref.watch(rewardSongControllerProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(heading, style: textTheme.titleLarge),
        Text(hint, style: textTheme.bodySmall),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.music_note),
          title: Text(rewardSong?.title ?? noSongLabel),
        ),
        OverflowBar(
          spacing: _buttonSpacing,
          children: [
            FilledButton.tonal(
              onPressed: () => _chooseSong(context, controller),
              child: Text(rewardSong == null ? chooseLabel : changeLabel),
            ),
            if (rewardSong != null)
              TextButton(
                onPressed: controller.removeSong,
                child: const Text(removeLabel),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _chooseSong(
    BuildContext context,
    RewardSongController controller,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.chooseSong();
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text(chooseFailedMessage)),
      );
    }
  }
}
