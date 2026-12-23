import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/formatting/calendar_date_format.dart';
import 'package:lucerna/core/formatting/reading_time_format.dart';
import 'package:lucerna/core/widgets/centred_content.dart';
import 'package:lucerna/core/widgets/empty_state.dart';
import 'package:lucerna/features/routine/domain/models/routine_stats.dart';
import 'package:lucerna/features/routine/domain/models/streak_milestone.dart';
import 'package:lucerna/features/routine/presentation/controllers/routine_controller.dart';

class RoutineScreen extends ConsumerWidget {
  const RoutineScreen({super.key});

  static const title = 'Routine';
  static const heading = 'Reading routine';
  static const lastSevenDaysHeading = 'Last 7 days';
  static const dailyGoalLabel = 'Daily goal';
  static const goalReachedMessage = 'Goal reached today';
  static const loadFailedMessage = 'Could not load your reading routine.';

  static const twoColumnMinimumWidth = 840.0;
  static const maximumTwoColumnWidth = 960.0;
  static const maximumColumnWidth = 560.0;
  static const _columnSpacing = 24.0;
  static const _padding = EdgeInsets.all(24);
  static const _sectionSpacing = 16.0;
  static const _headingSpacing = 12.0;

  static String streakLabel(int streakDays) =>
      streakDays == 1 ? '1-day streak' : '$streakDays-day streak';

  static String minutesLeftMessage(int minutesLeft) =>
      '${ReadingTimeFormat.full(minutesLeft)} left to reach today\'s goal';

  static const streakMilestonesHeading = 'Streak milestones';
  static const newStreakMilestoneDismissLabel = 'Nice';

  static String newStreakMilestoneMessage(int days) =>
      'You reached a $days-day streak. Keep it going!';

  static String streakMilestoneDate(DateTime reachedOn) =>
      'Reached on ${CalendarDateFormat.full(reachedOn)}';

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
          onStreakMilestonesSeen: ref
              .read(routineControllerProvider.notifier)
              .markStreakMilestonesSeen,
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
    required this.onStreakMilestonesSeen,
  });

  final RoutineStats stats;
  final ValueChanged<int> onDailyGoalSelected;
  final VoidCallback onStreakMilestonesSeen;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final bool hasRoomForTwoColumns =
          constraints.maxWidth >= RoutineScreen.twoColumnMinimumWidth;
      return CentredContent(
        maximumWidth: hasRoomForTwoColumns
            ? RoutineScreen.maximumTwoColumnWidth
            : RoutineScreen.maximumColumnWidth,
        padding: RoutineScreen._padding,
        builder: (context, contentPadding) => ListView(
          padding: contentPadding,
          children: [
            if (stats.newStreakMilestone case final newStreakMilestone?) ...[
              _NewStreakMilestoneCard(
                milestone: newStreakMilestone,
                onDismissed: onStreakMilestonesSeen,
              ),
              const SizedBox(height: RoutineScreen._sectionSpacing),
            ],
            if (hasRoomForTwoColumns)
              _besideEachOther()
            else ...[
              _today(),
              const SizedBox(height: RoutineScreen._sectionSpacing),
              _history(),
            ],
          ],
        ),
      );
    },
  );

  Widget _besideEachOther() => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RoutineScreen._columnSpacing,
      children: [
        Expanded(child: _RoutineCard(child: _today())),
        Expanded(child: _RoutineCard(child: _history())),
      ],
    ),
  );

  Widget _today() => _TodaySummary(stats: stats);

  Widget _history() =>
      _ReadingHistory(stats: stats, onDailyGoalSelected: onDailyGoalSelected);
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card.filled(
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    margin: EdgeInsets.zero,
    child: Padding(padding: RoutineScreen._padding, child: child),
  );
}

class _TodaySummary extends StatelessWidget {
  const _TodaySummary({required this.stats});

  final RoutineStats stats;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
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
    ],
  );
}

class _ReadingHistory extends StatelessWidget {
  const _ReadingHistory({
    required this.stats,
    required this.onDailyGoalSelected,
  });

  final RoutineStats stats;
  final ValueChanged<int> onDailyGoalSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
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
      if (stats.streakMilestones.isNotEmpty) ...[
        const SizedBox(height: RoutineScreen._sectionSpacing),
        Text(
          RoutineScreen.streakMilestonesHeading,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        for (final milestone in stats.streakMilestones)
          ListTile(
            leading: const Icon(Icons.military_tech),
            title: Text(RoutineScreen.streakLabel(milestone.days)),
            subtitle: Text(
              RoutineScreen.streakMilestoneDate(milestone.reachedOn),
            ),
          ),
      ],
    ],
  );
}

class _NewStreakMilestoneCard extends StatelessWidget {
  const _NewStreakMilestoneCard({
    required this.milestone,
    required this.onDismissed,
  });

  final StreakMilestone milestone;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) => Card.filled(
    color: Theme.of(context).colorScheme.primaryContainer,
    child: ListTile(
      leading: const Icon(Icons.celebration),
      title: Text(RoutineScreen.newStreakMilestoneMessage(milestone.days)),
      trailing: TextButton(
        onPressed: onDismissed,
        child: const Text(RoutineScreen.newStreakMilestoneDismissLabel),
      ),
    ),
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
            backgroundColor: Theme.of(context).colorScheme.surfaceDim,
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
