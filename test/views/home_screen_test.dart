import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/providers.dart';
import 'package:lucerna/views/library_screen.dart';
import 'package:lucerna/views/lucerna_app.dart';
import 'package:lucerna/views/routine_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/in_memory_progress_repository.dart';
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
}
