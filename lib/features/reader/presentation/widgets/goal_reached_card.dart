import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/formatting/reading_time_format.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/features/reader/domain/models/goal_reached.dart';

class GoalReachedCard extends StatelessWidget {
  const GoalReachedCard({
    super.key,
    required this.goalReached,
    required this.theme,
    required this.hasRewardSong,
    required this.isSongPlaying,
    required this.onPlaySong,
    required this.onStopSong,
    required this.onClose,
  });

  static const title = 'Goal reached';
  static const playSongLabel = 'Play my song';
  static const stopSongLabel = 'Stop song';
  static const closeLabel = 'Close';

  static String summary(GoalReached goalReached) => [
    '${ReadingTimeFormat.full(goalReached.minutesReadToday)} today',
    if (_percentOf(goalReached.progressGainedToday) >= 1)
      '${_percentOf(goalReached.progressGainedToday)}% further',
    goalReached.streakDays == 1
        ? '1-day streak'
        : '${goalReached.streakDays}-day streak',
  ].join(' · ');

  static int _percentOf(double fraction) => (fraction * _percent).round();

  static const _percent = 100;
  static const _margin = EdgeInsets.symmetric(horizontal: 16, vertical: 8);
  static const _padding = EdgeInsets.fromLTRB(16, 12, 8, 4);
  static const _lineSpacing = 4.0;
  static const _cornerRadius = BorderRadius.all(Radius.circular(12));
  static const _borderOpacity = 0.3;

  final GoalReached goalReached;
  final ReaderTheme theme;
  final bool hasRewardSong;
  final bool isSongPlaying;
  final VoidCallback onPlaySong;
  final VoidCallback onStopSong;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final textColor = Color(theme.textColorValue);
    return Card(
      margin: _margin,
      color: Color(theme.backgroundColorValue),
      shape: RoundedRectangleBorder(
        borderRadius: _cornerRadius,
        side: BorderSide(color: textColor.withValues(alpha: _borderOpacity)),
      ),
      child: Padding(
        padding: _padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: _lineSpacing,
          children: [
            Row(
              spacing: _lineSpacing * 2,
              children: [
                Icon(Icons.emoji_events_outlined, color: textColor),
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(color: textColor),
                ),
              ],
            ),
            Text(
              summary(goalReached),
              style: textTheme.bodyMedium?.copyWith(color: textColor),
            ),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: onClose, child: const Text(closeLabel)),
                if (hasRewardSong)
                  isSongPlaying
                      ? FilledButton.icon(
                          onPressed: onStopSong,
                          icon: const Icon(Icons.stop),
                          label: const Text(stopSongLabel),
                        )
                      : FilledButton.icon(
                          onPressed: onPlaySong,
                          icon: const Icon(Icons.music_note),
                          label: const Text(playSongLabel),
                        ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
