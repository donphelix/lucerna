import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/app/lucerna_app.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/library/library_providers.dart';
import 'package:lucerna/features/library/presentation/library_screen.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/features/routine/presentation/routine_screen.dart';
import 'package:lucerna/features/routine/routine_providers.dart';
import 'package:lucerna/features/settings/presentation/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/in_memory_progress_repository.dart';
import '../support/fixed_finished_book_counter.dart';
import '../support/in_memory_session_repository.dart';
import '../support/in_memory_settings_repository.dart';
import '../support/in_memory_book_repository.dart';

void main() {
  Finder visibleText(String text) => find.text(text, skipOffstage: true);

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(InMemoryBookRepository()),
          progressRepositoryProvider.overrideWithValue(
            InMemoryProgressRepository(),
          ),
          finishedBookCounterProvider.overrideWithValue(
            const FixedFinishedBookCounter(),
          ),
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

    expect(visibleText(SettingsScreen.readingHeading), findsOneWidget);
  });
}
