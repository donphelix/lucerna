import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/settings/models/reader_font.dart';
import 'package:lucerna/core/settings/models/reader_line_spacing.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/reader_theme_choice.dart';
import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';
import 'package:lucerna/core/widgets/reader_settings_form.dart';
import 'package:lucerna/features/reminder/data/services/reminder_refresher.dart';
import 'package:lucerna/features/reminder/presentation/widgets/reminder_settings_section.dart';
import 'package:lucerna/features/reminder/reminder_providers.dart';
import 'package:lucerna/features/settings/domain/models/picked_song.dart';
import 'package:lucerna/features/settings/presentation/screens/settings_screen.dart';
import 'package:lucerna/features/settings/presentation/widgets/reward_song_section.dart';
import 'package:lucerna/features/settings/presentation/widgets/theme_times_section.dart';
import 'package:lucerna/features/settings/settings_providers.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/fake_reminders.dart';
import '../../../../support/fake_song_file_picker.dart';
import '../../../../support/in_memory_book_repository.dart';
import '../../../../support/in_memory_reward_song_library.dart';
import '../../../../support/in_memory_session_repository.dart';
import '../../../../support/in_memory_settings_repository.dart';

void main() {
  late InMemorySettingsRepository settings;
  late FakeReminders reminders;
  late InMemoryRewardSongLibrary rewardSongs;
  late FakeSongFilePicker songFilePicker;

  setUp(() {
    settings = InMemorySettingsRepository();
    reminders = FakeReminders();
    rewardSongs = InMemoryRewardSongLibrary();
    songFilePicker = FakeSongFilePicker(
      PickedSong(fileName: 'Victory Lap.mp3', bytes: Uint8List(3)),
    );
  });

  Future<void> pumpSettings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settings),
          reminderSchedulerProvider.overrideWithValue(reminders),
          rewardSongLibraryProvider.overrideWithValue(rewardSongs),
          songFilePickerProvider.overrideWith((ref) => songFilePicker),
          reminderRefresherProvider.overrideWithValue(
            ReminderRefresher(
              refreshRequests: const [],
              settings: settings,
              sessions: InMemorySessionRepository(),
              books: InMemoryBookRepository(),
              scheduler: reminders,
              clock: () => DateTime(2026, 12, 1, 9),
            ),
          ),
        ],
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

  testWidgets('turns the daily reminder on after asking to notify', (
    tester,
  ) async {
    await pumpSettings(tester);

    await tester.tap(find.text(ReminderSettingsSection.switchLabel));
    await tester.pumpAndSettle();

    expect(reminders.permissionRequestCount, 1);
    expect(settings.storedReminderSettings.isEnabled, isTrue);
    expect(reminders.scheduledReminders, isNotEmpty);
  });

  testWidgets('keeps the reminder off when notifications are not allowed', (
    tester,
  ) async {
    reminders.isPermissionGranted = false;
    await pumpSettings(tester);

    await tester.tap(find.text(ReminderSettingsSection.switchLabel));
    await tester.pumpAndSettle();

    expect(settings.storedReminderSettings.isEnabled, isFalse);
    expect(reminders.scheduledReminders, isEmpty);
    expect(
      find.text(ReminderSettingsSection.permissionDeniedMessage),
      findsOneWidget,
    );
  });

  testWidgets('says so when the reminder cannot be set', (tester) async {
    reminders.permissionFailure = Exception('notifications unavailable');
    await pumpSettings(tester);

    await tester.tap(find.text(ReminderSettingsSection.switchLabel));
    await tester.pumpAndSettle();

    expect(settings.storedReminderSettings.isEnabled, isFalse);
    expect(find.text(ReminderSettingsSection.failedMessage), findsOneWidget);
  });

  testWidgets('turns the reminder off without asking', (tester) async {
    settings.storedReminderSettings = const ReminderSettings(isEnabled: true);
    await pumpSettings(tester);

    await tester.tap(find.text(ReminderSettingsSection.switchLabel));
    await tester.pumpAndSettle();

    expect(reminders.permissionRequestCount, 0);
    expect(settings.storedReminderSettings.isEnabled, isFalse);
    expect(reminders.scheduledReminders, isEmpty);
  });

  testWidgets('turns the second reminder off', (tester) async {
    settings.storedReminderSettings = const ReminderSettings(
      isEnabled: true,
      remindsFromMorning: false,
    );
    await pumpSettings(tester);

    await tester.tap(find.text(ReminderSettingsSection.remindAgainLabel));
    await tester.pumpAndSettle();

    expect(settings.storedReminderSettings.remindsAgain, isFalse);
    expect(
      reminders.scheduledReminders.where(
        (reminder) => reminder.showAt.hour != 19,
      ),
      isEmpty,
    );
  });

  testWidgets('turns the morning reminders off', (tester) async {
    settings.storedReminderSettings = const ReminderSettings(isEnabled: true);
    await pumpSettings(tester);
    expect(find.text('7:00 AM'), findsWidgets);

    await tester.tap(find.text(ReminderSettingsSection.fromMorningLabel));
    await tester.pumpAndSettle();

    expect(settings.storedReminderSettings.remindsFromMorning, isFalse);
    expect(
      reminders.scheduledReminders.where(
        (reminder) => reminder.showAt.hour < 19,
      ),
      isEmpty,
    );
  });

  testWidgets('shows the reminder time', (tester) async {
    settings.storedReminderSettings = const ReminderSettings(
      isEnabled: true,
      minutesAfterMidnight: 20 * 60 + 30,
    );
    await pumpSettings(tester);

    expect(find.text('8:30 PM'), findsOneWidget);
  });

  testWidgets('chooses a reward song and removes it', (tester) async {
    await pumpSettings(tester);
    expect(find.text(RewardSongSection.noSongLabel), findsOneWidget);

    await tester.tap(find.text(RewardSongSection.chooseLabel));
    await tester.pumpAndSettle();
    expect(find.text('Victory Lap'), findsOneWidget);
    expect(rewardSongs.rewardSong?.title, 'Victory Lap');

    await tester.tap(find.text(RewardSongSection.removeLabel));
    await tester.pumpAndSettle();
    expect(find.text(RewardSongSection.noSongLabel), findsOneWidget);
    expect(rewardSongs.rewardSong, isNull);
  });

  testWidgets('keeps the song when choosing is cancelled', (tester) async {
    songFilePicker = FakeSongFilePicker();
    await pumpSettings(tester);

    await tester.tap(find.text(RewardSongSection.chooseLabel));
    await tester.pumpAndSettle();

    expect(find.text(RewardSongSection.noSongLabel), findsOneWidget);
  });

  testWidgets('shows the theme times and uses them in the theme hint', (
    tester,
  ) async {
    settings.storedThemeTimes = const ThemeTimes(dayStartsAt: 5 * 60);
    await pumpSettings(tester);

    expect(find.text(ThemeTimesSection.heading), findsOneWidget);
    expect(find.text('5:00 AM'), findsOneWidget);
    expect(
      find.text('Day from 5:00 AM, Evening from 6:00 PM, Night from 9:00 PM'),
      findsOneWidget,
    );
  });

  testWidgets('changes when a theme starts', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text(ThemeTimesSection.startLabel(ReaderTheme.day)));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '5');
    await tester.enterText(find.byType(TextFormField).last, '30');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(settings.storedThemeTimes.dayStartsAt, 5 * 60 + 30);
    expect(find.text('5:30 AM'), findsOneWidget);
  });

  testWidgets('restores the default theme times', (tester) async {
    settings.storedThemeTimes = const ThemeTimes(dayStartsAt: 5 * 60);
    await pumpSettings(tester);

    await tester.tap(find.text(ThemeTimesSection.restoreDefaultsLabel));
    await tester.pumpAndSettle();

    expect(settings.storedThemeTimes, const ThemeTimes());
    expect(find.text(ThemeTimesSection.restoreDefaultsLabel), findsNothing);
  });
}
