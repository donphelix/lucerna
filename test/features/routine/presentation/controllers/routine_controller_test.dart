import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/reader/domain/models/reader_event.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/features/routine/domain/models/routine_stats.dart';
import 'package:lucerna/features/routine/presentation/controllers/routine_controller.dart';
import 'package:lucerna/features/routine/routine_providers.dart';
import 'package:lucerna/formats/models/locator.dart';

import '../../../../support/fixed_finished_book_counter.dart';
import '../../../../support/in_memory_session_repository.dart';
import '../../../../support/in_memory_settings_repository.dart';
import '../../../../support/in_memory_streak_milestone_repository.dart';

void main() {
  late InMemoryStreakMilestoneRepository streakMilestones;

  setUp(() => streakMilestones = InMemoryStreakMilestoneRepository());

  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late InMemorySessionRepository sessions;
  late InMemorySettingsRepository settings;
  late ProviderContainer container;
  late StreamController<void> appShownEvents;

  setUp(() {
    now = DateTime(2026, 11, 29, 20);
    sessions = InMemorySessionRepository({
      DateTime(2026, 11, 29): 12,
      DateTime(2026, 11, 28): 20,
      DateTime(2026, 11, 27): 25,
    });
    settings = InMemorySettingsRepository(storedDailyGoalMinutes: 20);
    appShownEvents = StreamController<void>.broadcast();
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        appShownProvider.overrideWithValue(appShownEvents.stream),
        finishedBookCounterProvider.overrideWithValue(
          const FixedFinishedBookCounter(),
        ),
        streakMilestoneRepositoryProvider.overrideWithValue(streakMilestones),
        sessionRepositoryProvider.overrideWithValue(sessions),
        settingsRepositoryProvider.overrideWithValue(settings),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await appShownEvents.close();
  });

  Future<RoutineStats> routineStats() =>
      container.read(routineControllerProvider.future);

  test('builds the routine from recorded minutes and the daily goal', () async {
    final stats = await routineStats();

    expect(stats.goalMinutes, 20);
    expect(stats.todayMinutes, 12);
    expect(stats.streakDays, 2);
    expect(stats.minutesForLastSevenDays, [0, 0, 0, 0, 25, 20, 12]);
  });

  test('saves a new daily goal and rebuilds the routine', () async {
    await routineStats();

    await container.read(routineControllerProvider.notifier).setDailyGoal(10);

    expect(settings.storedDailyGoalMinutes, 10);
    final stats = await routineStats();
    expect(stats.hasMetGoalToday, isTrue);
    expect(stats.streakDays, 3);
  });

  test('keeps the daily goal within sensible bounds', () async {
    await routineStats();

    await container
        .read(routineControllerProvider.notifier)
        .setDailyGoal(10000);

    expect(
      settings.storedDailyGoalMinutes,
      RoutineController.longestGoalMinutes,
    );
  });

  test('offers the suggested goals plus the current one, in order', () {
    expect(RoutineController.goalChoicesIncluding(45), [
      30,
      45,
      60,
      90,
      120,
      180,
      240,
    ]);
    expect(
      RoutineController.goalChoicesIncluding(60),
      RoutineController.suggestedGoalMinutes,
    );
  });

  test('rebuilds after a reading session is recorded', () async {
    await routineStats();
    final readerEvents = container.read(readerEventsProvider);

    PositionChanged positionAt(double bookProgression) => PositionChanged(
      Locator(
        bookId: 'walden',
        chapterIndex: 0,
        chapterProgression: bookProgression,
        bookProgression: bookProgression,
      ),
    );

    readerEvents.emit(const BookOpened('walden'));
    readerEvents.emit(positionAt(0.1));
    await pumpEventQueue();
    now = now.add(const Duration(minutes: 2));
    readerEvents.emit(positionAt(0.11));
    readerEvents.emit(const BookClosed('walden'));
    await pumpEventQueue();

    expect(sessions.addedSessions.single.duration, const Duration(minutes: 2));
    expect(container.read(routineControllerProvider).isLoading, isTrue);
  });

  test(
    'moves on to a new day when the app is shown again after midnight',
    () async {
      expect((await routineStats()).todayMinutes, 12);

      now = DateTime(2026, 11, 30, 7);
      appShownEvents.add(null);
      await pumpEventQueue();

      final stats = await routineStats();
      expect(stats.today, DateTime(2026, 11, 30));
      expect(stats.todayMinutes, 0);
      expect(stats.minutesForLastSevenDays, [0, 0, 0, 25, 20, 12, 0]);
      expect(stats.streakDays, 0);
    },
  );
}
