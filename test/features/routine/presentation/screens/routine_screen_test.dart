import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/routine/domain/models/reading_session.dart';
import 'package:lucerna/features/routine/presentation/screens/routine_screen.dart';
import 'package:lucerna/features/routine/routine_providers.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/fixed_finished_book_counter.dart';
import '../../../../support/in_memory_session_repository.dart';
import '../../../../support/in_memory_settings_repository.dart';
import '../../../../support/in_memory_streak_milestone_repository.dart';

void main() {
  late InMemoryStreakMilestoneRepository streakMilestones;

  setUp(() => streakMilestones = InMemoryStreakMilestoneRepository());

  final sunday = DateTime(2026, 11, 29, 20);

  Future<InMemorySettingsRepository> pumpRoutine(
    WidgetTester tester, {
    required Map<DateTime, int> minutesByDay,
    int goalMinutes = 20,
  }) async {
    final settings = InMemorySettingsRepository(
      storedDailyGoalMinutes: goalMinutes,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => sunday),
          finishedBookCounterProvider.overrideWithValue(
            const FixedFinishedBookCounter(),
          ),
          streakMilestoneRepositoryProvider.overrideWithValue(streakMilestones),
          sessionRepositoryProvider.overrideWithValue(
            InMemorySessionRepository(minutesByDay),
          ),
          settingsRepositoryProvider.overrideWithValue(settings),
        ],
        child: const MaterialApp(home: RoutineScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return settings;
  }

  group('in a window', () {
    Future<(Rect, Rect)> todayAndGoalAt(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpRoutine(tester, minutesByDay: {});
      return (
        tester.getRect(find.byType(CircularProgressIndicator)),
        tester.getRect(find.text(RoutineScreen.dailyGoalLabel)),
      );
    }

    testWidgets('puts the history beside today when it is wide', (
      tester,
    ) async {
      final (today, goal) = await todayAndGoalAt(tester, const Size(1440, 900));

      expect(goal.left, greaterThan(today.right));
      expect(tester.takeException(), isNull);
    });

    testWidgets('puts the history below today when it is narrow', (
      tester,
    ) async {
      final (today, goal) = await todayAndGoalAt(tester, const Size(400, 900));

      expect(goal.top, greaterThan(today.bottom));
      expect(goal.left, lessThan(today.right));
    });
  });

  testWidgets('shows today against the goal, the streak and the minutes left', (
    tester,
  ) async {
    await pumpRoutine(
      tester,
      minutesByDay: {DateTime(2026, 11, 29): 12, DateTime(2026, 11, 28): 30},
    );

    expect(find.text(RoutineScreen.todayRingLabel(12, 20)), findsOneWidget);
    expect(find.text('12 min\nof 20 min'), findsOneWidget);
    expect(find.text(RoutineScreen.streakLabel(1)), findsOneWidget);
    expect(find.text(RoutineScreen.minutesLeftMessage(8)), findsOneWidget);
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          )
          .value,
      0.6,
    );
  });

  testWidgets('celebrates a goal reached today', (tester) async {
    await pumpRoutine(tester, minutesByDay: {DateTime(2026, 11, 29): 25});

    expect(find.text(RoutineScreen.goalReachedMessage), findsOneWidget);
    expect(find.text(RoutineScreen.streakLabel(1)), findsOneWidget);
  });

  testWidgets('labels the last seven days ending today', (tester) async {
    await pumpRoutine(tester, minutesByDay: {});

    final weekdayInitials = tester
        .widgetList<Text>(
          find.descendant(of: find.byType(Row), matching: find.byType(Text)),
        )
        .map((text) => text.data)
        .where(
          (label) =>
              label != null &&
              label.length == 1 &&
              RegExp('[A-Z]').hasMatch(label),
        )
        .toList();
    expect(weekdayInitials, ['M', 'T', 'W', 'T', 'F', 'S', 'S']);
  });

  testWidgets('changes and remembers the daily goal', (tester) async {
    final settings = await pumpRoutine(
      tester,
      minutesByDay: {DateTime(2026, 11, 29): 12},
    );

    await tester.ensureVisible(find.text(RoutineScreen.goalChoiceLabel(20)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(RoutineScreen.goalChoiceLabel(20)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(RoutineScreen.goalChoiceLabel(180)).last);
    await tester.pumpAndSettle();

    expect(settings.storedDailyGoalMinutes, 180);
    expect(find.text('2 h 48 min left to reach today\'s goal'), findsOneWidget);
  });

  test('counts the books finished this year', () {
    expect(RoutineScreen.booksFinishedLabel(0), '0 books finished this year');
    expect(RoutineScreen.booksFinishedLabel(1), '1 book finished this year');
  });

  testWidgets('shows reading time in hours and minutes', (tester) async {
    await pumpRoutine(
      tester,
      minutesByDay: {DateTime(2026, 11, 29): 135},
      goalMinutes: 180,
    );

    expect(find.text('2 h 15 min\nof 3 h'), findsOneWidget);
    expect(find.text('45 min left to reach today\'s goal'), findsOneWidget);
    expect(find.text('2h15'), findsOneWidget);
  });

  testWidgets('shows how much further through the book you got today', (
    tester,
  ) async {
    final sessions = InMemorySessionRepository({DateTime(2026, 11, 29): 40})
      ..addedSessions.add(
        ReadingSession(
          bookId: 'walden',
          startedAt: DateTime(2026, 11, 29, 19),
          endedAt: DateTime(2026, 11, 29, 19, 40),
          startProgress: 0.34,
          endProgress: 0.46,
        ),
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => sunday),
          finishedBookCounterProvider.overrideWithValue(
            const FixedFinishedBookCounter(),
          ),
          sessionRepositoryProvider.overrideWithValue(sessions),
          streakMilestoneRepositoryProvider.overrideWithValue(streakMilestones),
          settingsRepositoryProvider.overrideWithValue(
            InMemorySettingsRepository(),
          ),
        ],
        child: const MaterialApp(home: RoutineScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('12% further through your book today'), findsOneWidget);
  });

  test('says less than 1% for a small step forward', () {
    expect(
      RoutineScreen.progressGainedMessage(0.004),
      'Less than 1% further through your book today',
    );
  });

  testWidgets('celebrates a new streak milestone once and lists it', (
    tester,
  ) async {
    await pumpRoutine(
      tester,
      minutesByDay: {
        DateTime(2026, 11, 27): 20,
        DateTime(2026, 11, 28): 20,
        DateTime(2026, 11, 29): 20,
      },
    );
    expect(
      find.text(RoutineScreen.newStreakMilestoneMessage(3)),
      findsOneWidget,
    );

    await tester.tap(find.text(RoutineScreen.newStreakMilestoneDismissLabel));
    await tester.pumpAndSettle();

    expect(find.text(RoutineScreen.newStreakMilestoneMessage(3)), findsNothing);
    await tester.scrollUntilVisible(
      find.text(RoutineScreen.streakMilestonesHeading),
      100,
    );
    expect(find.text('Reached on 29 Nov 2026'), findsOneWidget);
  });
}
