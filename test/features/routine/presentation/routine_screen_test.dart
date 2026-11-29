import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/routine/presentation/routine_screen.dart';
import 'package:lucerna/features/routine/routine_providers.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/in_memory_session_repository.dart';
import '../../../support/in_memory_settings_repository.dart';

void main() {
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

  testWidgets('shows today against the goal, the streak and the minutes left', (
    tester,
  ) async {
    await pumpRoutine(
      tester,
      minutesByDay: {DateTime(2026, 11, 29): 12, DateTime(2026, 11, 28): 30},
    );

    expect(find.text('12 / 20\nmin today'), findsOneWidget);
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

    await tester.tap(find.text(RoutineScreen.goalChoiceLabel(20)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(RoutineScreen.goalChoiceLabel(10)).last);
    await tester.pumpAndSettle();

    expect(settings.storedDailyGoalMinutes, 10);
    expect(find.text(RoutineScreen.goalReachedMessage), findsOneWidget);
  });
}
