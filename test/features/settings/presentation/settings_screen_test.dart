import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/settings/reader_font.dart';
import 'package:lucerna/core/settings/reader_line_spacing.dart';
import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/core/settings/reader_theme_choice.dart';
import 'package:lucerna/core/widgets/reader_settings_form.dart';
import 'package:lucerna/features/settings/presentation/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/in_memory_settings_repository.dart';

void main() {
  late InMemorySettingsRepository settings;

  setUp(() => settings = InMemorySettingsRepository());

  Future<void> pumpSettings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows and remembers the reading defaults', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text(ReaderFont.sans.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ReaderLineSpacing.spacious.label));
    await tester.pumpAndSettle();

    expect(settings.storedReaderSettings.font, ReaderFont.sans);
    expect(
      settings.storedReaderSettings.lineSpacing,
      ReaderLineSpacing.spacious,
    );
  });

  testWidgets('restores the default reading settings', (tester) async {
    settings.storedReaderSettings = const ReaderSettings(
      themeChoice: ReaderThemeChoice.night,
      font: ReaderFont.original,
      fontScale: 1.5,
    );
    await pumpSettings(tester);

    await tester.tap(find.text(ReaderSettingsForm.restoreDefaultsLabel));
    await tester.pumpAndSettle();

    final restoredSettings = settings.storedReaderSettings;
    expect(restoredSettings.themeChoice, ReaderSettings.defaultThemeChoice);
    expect(restoredSettings.font, ReaderSettings.defaultFont);
    expect(restoredSettings.fontScale, ReaderSettings.defaultFontScale);
  });
}
