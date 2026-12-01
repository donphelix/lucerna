import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/formatting/reading_time_format.dart';
import 'package:lucerna/core/widgets/empty_state.dart';
import 'package:lucerna/features/routine/domain/routine_stats.dart';
import 'package:lucerna/features/routine/presentation/routine_controller.dart';

class RoutineScreen extends ConsumerWidget {
  const RoutineScreen({super.key});

  static const title = 'Routine';
  static const heading = 'Reading routine';
  static const lastSevenDaysHeading = 'Last 7 days';
  static const dailyGoalLabel = 'Daily goal';
  static const goalReachedMessage = 'Goal reached today';
  static const loadFailedMessage = 'Could not load your reading routine.';

  static const _padding = EdgeInsets.all(24);
  static const _sectionSpacing = 16.0;
  static const _headingSpacing = 12.0;

  static String streakLabel(int streakDays) =>
      streakDays == 1 ? '1-day streak' : '$streakDays-day streak';

  static String minutesLeftMessage(int minutesLeft) =>
      '${ReadingTimeFormat.full(minutesLeft)} left to reach today\'s goal';

  static String booksFinishedLabel(int booksFinished) => booksFinished == 1
      ? '1 book finished this year'
      : '$booksFinished books finished this year';

  static String goalChoiceLabel(int goalMinutes) =>
      ReadingTimeFormat.full(goalMinutes);

  static String todayRingLabel(int todayMinutes, int goalMinutes) =>
      '${ReadingTimeFormat.full(todayMinutes)}\n'
      'of ${ReadingTimeFormat.full(goalMinutes)}';

  static String progressGainedMessage(double progressGained) {
    final percentGained = (progressGained * _percent).round();
    return percentGained < 1
        ? 'Less than 1% further through your book today'
        : '$percentGained% further through your book today';
  }

  static const _percent = 100;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routine = ref.watch(routineControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(heading)),
      body: switch (routine) {
        AsyncData(value: final stats) => _RoutineOverview(
          stats: stats,
          onDailyGoalSelected: ref
              .read(routineControllerProvider.notifier)
              .setDailyGoal,
        ),
        AsyncError() => const EmptyState(
          icon: Icons.error_outline,
          message: loadFailedMessage,
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _RoutineOverview extends StatelessWidget {
  const _RoutineOverview({
    required this.stats,
    required this.onDailyGoalSelected,
  });

  final RoutineStats stats;
  final ValueChanged<int> onDailyGoalSelected;

  @override
  Widget build(BuildContext context) => ListView(
    padding: RoutineScreen._padding,
    children: [
      _TodayRing(stats: stats),
      if (stats.progressGainedToday > 0) ...[
        const SizedBox(height: RoutineScreen._headingSpacing),
        Text(
          RoutineScreen.progressGainedMessage(stats.progressGainedToday),
          textAlign: TextAlign.center,
        ),
      ],
      const SizedBox(height: RoutineScreen._sectionSpacing),
      ListTile(
        leading: const Icon(Icons.local_fire_department),
        title: Text(RoutineScreen.streakLabel(stats.streakDays)),
        subtitle: Text(
          stats.hasMetGoalToday
              ? RoutineScreen.goalReachedMessage
              : RoutineScreen.minutesLeftMessage(stats.minutesLeftToday),
        ),
      ),
      ListTile(
        leading: const Icon(Icons.task_alt),
        title: Text(
          RoutineScreen.booksFinishedLabel(stats.booksFinishedThisYear),
        ),
      ),
      const SizedBox(height: RoutineScreen._sectionSpacing),
      Text(
        RoutineScreen.lastSevenDaysHeading,
        style: Theme.of(context).textTheme.titleSmall,
      ),
      const SizedBox(height: RoutineScreen._headingSpacing),
      _WeekBars(stats: stats),
      const SizedBox(height: RoutineScreen._sectionSpacing),
      ListTile(
        title: const Text(RoutineScreen.dailyGoalLabel),
        trailing: DropdownButton<int>(
          value: stats.goalMinutes,
          items: [
            for (final goalMinutes in RoutineController.goalChoicesIncluding(
              stats.goalMinutes,
            ))
              DropdownMenuItem(
                value: goalMinutes,
                child: Text(RoutineScreen.goalChoiceLabel(goalMinutes)),
              ),
          ],
          onChanged: (selectedGoalMinutes) {
            if (selectedGoalMinutes != null) {
              onDailyGoalSelected(selectedGoalMinutes);
            }
          },
        ),
      ),
    ],
  );
}

class _TodayRing extends StatelessWidget {
  const _TodayRing({required this.stats});

  static const _diameter = 160.0;
  static const _strokeWidth = 12.0;

  final RoutineStats stats;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox.square(
      dimension: _diameter,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: stats.todayGoalProgress,
            strokeWidth: _strokeWidth,
          ),
          Center(
            child: Text(
              RoutineScreen.todayRingLabel(
                stats.todayMinutes,
                stats.goalMinutes,
              ),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
    ),
  );
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.stats});

  static const _weekdayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _chartHeight = 140.0;
  static const _tallestBarHeight = 90.0;
  static const _labelSpacing = 4.0;
  static const _barMargin = EdgeInsets.symmetric(horizontal: 6);
  static const _barCornerRadius = BorderRadius.all(Radius.circular(4));

  final RoutineStats stats;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.labelSmall;
    final scaleTopMinutes = [
      stats.goalMinutes,
      ...stats.minutesForLastSevenDays,
    ].reduce(max);
    final days = stats.lastSevenDays;

    return SizedBox(
      height: _chartHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (dayIndex, minutesRead)
              in stats.minutesForLastSevenDays.indexed)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    ReadingTimeFormat.compact(minutesRead),
                    style: labelStyle,
                  ),
                  const SizedBox(height: _labelSpacing),
                  Container(
                    height: _tallestBarHeight * minutesRead / scaleTopMinutes,
                    margin: _barMargin,
                    decoration: BoxDecoration(
                      color: minutesRead >= stats.goalMinutes
                          ? colorScheme.primary
                          : colorScheme.primaryContainer,
                      borderRadius: _barCornerRadius,
                    ),
                  ),
                  const SizedBox(height: _labelSpacing),
                  Text(
                    _weekdayInitials[days[dayIndex].weekday - DateTime.monday],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
