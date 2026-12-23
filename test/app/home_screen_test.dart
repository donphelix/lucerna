import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/app/lucerna_app.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/library/library_providers.dart';
import 'package:lucerna/features/library/presentation/screens/library_screen.dart';
import 'package:lucerna/features/reader/presentation/screens/reader_screen.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/features/reminder/reminder_providers.dart';
import 'package:lucerna/features/routine/presentation/screens/routine_screen.dart';
import 'package:lucerna/features/routine/routine_providers.dart';
import 'package:lucerna/features/reminder/presentation/widgets/reminder_settings_section.dart';
import 'package:lucerna/features/settings/presentation/screens/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_reminders.dart';
import '../support/fixed_finished_book_counter.dart';
import '../support/in_memory_book_repository.dart';
import '../support/in_memory_progress_repository.dart';
import '../support/in_memory_reward_song_library.dart';
import '../support/in_memory_session_repository.dart';
import '../support/in_memory_settings_repository.dart';
import '../support/in_memory_streak_milestone_repository.dart';

void main() {
  late InMemoryStreakMilestoneRepository streakMilestones;

  setUp(() => streakMilestones = InMemoryStreakMilestoneRepository());

  Finder visibleText(String text) => find.text(text, skipOffstage: true);

  late FakeReminders reminders;
  late InMemoryBookRepository books;

  setUp(() {
    reminders = FakeReminders();
    books = InMemoryBookRepository();
  });

  const phoneSize = Size(400, 800);
  const wideWindowSize = Size(1440, 900);

  Future<void> pumpApp(
    WidgetTester tester, {
    Size windowSize = phoneSize,
  }) async {
    tester.view.physicalSize = windowSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(books),
          reminderSchedulerProvider.overrideWithValue(reminders),
          reminderTapsProvider.overrideWithValue(reminders),
          rewardSongLibraryProvider.overrideWithValue(
            InMemoryRewardSongLibrary(),
          ),
          progressRepositoryProvider.overrideWithValue(
            InMemoryProgressRepository(),
          ),
          finishedBookCounterProvider.overrideWithValue(
            const FixedFinishedBookCounter(),
          ),
          streakMilestoneRepositoryProvider.overrideWithValue(streakMilestones),
          sessionRepositoryProvider.overrideWithValue(
            InMemorySessionRepository(),
          ),
          settingsRepositoryProvider.overrideWithValue(
            InMemorySettingsRepository(),
          ),
        ],
        child: const LucernaApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('opens on the empty library tab', (tester) async {
    await pumpApp(tester);

    expect(visibleText(LibraryScreen.emptyMessage), findsOneWidget);
    expect(visibleText(RoutineScreen.heading), findsNothing);
  });

  testWidgets('switches between the library and routine tabs', (tester) async {
    await pumpApp(tester);

    await tester.tap(
      find.widgetWithText(NavigationDestination, RoutineScreen.title),
    );
    await tester.pumpAndSettle();
    expect(visibleText(RoutineScreen.heading), findsOneWidget);
    expect(visibleText(LibraryScreen.emptyMessage), findsNothing);

    await tester.tap(
      find.widgetWithText(NavigationDestination, LibraryScreen.title),
    );
    await tester.pumpAndSettle();
    expect(visibleText(LibraryScreen.emptyMessage), findsOneWidget);
  });

  testWidgets('opens the settings tab', (tester) async {
    await pumpApp(tester);

    await tester.tap(
      find.widgetWithText(NavigationDestination, SettingsScreen.title),
    );
    await tester.pumpAndSettle();

    expect(visibleText(ReminderSettingsSection.heading), findsOneWidget);
  });

  testWidgets('moves the tabs to the side in a wide window', (tester) async {
    await pumpApp(tester, windowSize: wideWindowSize);

    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text(RoutineScreen.title),
      ),
    );
    await tester.pumpAndSettle();

    expect(visibleText(RoutineScreen.heading), findsOneWidget);
  });

  testWidgets('keeps the open tab when the window is resized', (tester) async {
    await pumpApp(tester);
    await tester.tap(
      find.widgetWithText(NavigationDestination, RoutineScreen.title),
    );
    await tester.pumpAndSettle();

    tester.view.physicalSize = wideWindowSize;
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(visibleText(RoutineScreen.heading), findsOneWidget);
  });

  testWidgets('a tapped reminder opens its book from any tab', (tester) async {
    final timeMachine = Book(
      id: 'time-machine',
      title: 'The Time Machine',
      author: 'H. G. Wells',
      formatId: 'epub',
      addedAt: DateTime(2026),
    );
    await books.add(timeMachine);
    await pumpApp(tester);
    await tester.tap(
      find.widgetWithText(NavigationDestination, SettingsScreen.title),
    );
    await tester.pumpAndSettle();

    reminders.tap(timeMachine.id);
    await tester.pumpAndSettle();

    final reader = tester.widget<ReaderScreen>(find.byType(ReaderScreen));
    expect(reader.book.id, timeMachine.id);
  });

  testWidgets('schedules the reminders when the app starts', (tester) async {
    await pumpApp(tester);

    expect(reminders.replaceCount, 1);
  });
}
