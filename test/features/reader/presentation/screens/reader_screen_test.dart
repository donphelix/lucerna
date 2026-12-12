import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/reward_song/models/reward_song.dart';
import 'package:lucerna/core/settings/models/reader_font.dart';
import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/reader_theme_choice.dart';
import 'package:lucerna/core/widgets/reader_settings_form.dart';
import 'package:lucerna/features/reader/domain/models/goal_reached.dart';
import 'package:lucerna/features/reader/domain/models/reading_pace.dart';
import 'package:lucerna/features/reader/presentation/screens/reader_screen.dart';
import 'package:lucerna/features/reader/presentation/widgets/goal_reached_card.dart';
import 'package:lucerna/features/reader/presentation/widgets/table_of_contents_sheet.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/formats/format_providers.dart';
import 'package:lucerna/formats/format_registry.dart';
import 'package:lucerna/formats/models/chapter_page.dart';
import 'package:lucerna/formats/models/locator.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/fake_format_support.dart';
import '../../../../support/fake_goal_celebrations.dart';
import '../../../../support/fake_reader_adapter.dart';
import '../../../../support/fake_song_player.dart';
import '../../../../support/fixed_reading_pace_repository.dart';
import '../../../../support/in_memory_progress_repository.dart';
import '../../../../support/in_memory_reward_song_library.dart';
import '../../../../support/in_memory_settings_repository.dart';

void main() {
  const fifthOfABookAnHour = ReadingPace(bookProgressPerHour: 0.2);

  final book = Book(
    id: 'walden',
    title: 'Walden',
    author: 'Henry David Thoreau',
    formatId: FakeFormatSupport.id,
    addedAt: DateTime(2026),
  );

  late InMemorySettingsRepository settings;
  late FakeGoalCelebrations goalCelebrations;
  late FakeSongPlayer songPlayer;
  late InMemoryRewardSongLibrary rewardSongs;

  setUp(() {
    settings = InMemorySettingsRepository();
    goalCelebrations = FakeGoalCelebrations();
    songPlayer = FakeSongPlayer();
    rewardSongs = InMemoryRewardSongLibrary();
  });

  Future<void> pumpReader(
    WidgetTester tester,
    FakeFixedLayoutReaderAdapter adapter,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          formatRegistryProvider.overrideWithValue(
            FormatRegistry([FakeFormatSupport(adapter)]),
          ),
          progressRepositoryProvider.overrideWithValue(
            InMemoryProgressRepository(),
          ),
          readingPaceRepositoryProvider.overrideWithValue(
            const FixedReadingPaceRepository(fifthOfABookAnHour),
          ),
          settingsRepositoryProvider.overrideWithValue(settings),
          goalCelebrationsProvider.overrideWithValue(goalCelebrations),
          songPlayerProvider.overrideWithValue(songPlayer),
          rewardSongLibraryProvider.overrideWithValue(rewardSongs),
        ],
        child: MaterialApp(home: ReaderScreen(book: book)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Offset pointInThird(WidgetTester tester, int thirdIndex) {
    final pageArea = tester.getRect(
      find.byKey(FakeFixedLayoutReaderAdapter.pageKey),
    );
    return Offset(
      pageArea.left + pageArea.width * (thirdIndex * 2 + 1) / 6,
      pageArea.center.dy,
    );
  }

  testWidgets('turns pages with the left and right tap zones', (tester) async {
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.tapAt(pointInThird(tester, 2));
    await tester.tapAt(pointInThird(tester, 0));

    expect(adapter.calls, ['open', 'next', 'previous']);
  });

  testWidgets('taps the edges and middle while scrolling', (tester) async {
    settings.storedReaderSettings = const ReaderSettings(
      layout: ReaderLayout.scrolled,
    );
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.tapAt(pointInThird(tester, 2));
    await tester.tapAt(pointInThird(tester, 0));
    await tester.tapAt(pointInThird(tester, 1));
    await tester.pump();

    expect(adapter.calls, ['open', 'next', 'previous']);
    expect(find.byTooltip(ReaderScreen.displayTooltip), findsOneWidget);
  });

  testWidgets('leaves drags to the page while scrolling', (tester) async {
    settings.storedReaderSettings = const ReaderSettings(
      layout: ReaderLayout.scrolled,
    );
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.dragFrom(pointInThird(tester, 2), const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(adapter.calls, ['open']);
  });

  testWidgets('turns pages with swipes', (tester) async {
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.flingFrom(
      pointInThird(tester, 1),
      const Offset(-300, 0),
      1000,
    );
    await tester.flingFrom(pointInThird(tester, 1), const Offset(300, 0), 1000);

    expect(adapter.calls, ['open', 'next', 'previous']);
  });

  testWidgets('turns pages with the arrow keys', (tester) async {
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);

    expect(adapter.calls, ['open', 'next', 'previous']);
  });

  testWidgets(
    'shows the menu from the middle and jumps to a chapter from the contents',
    (tester) async {
      final adapter = FakeReaderAdapter(
        tableOfContents: const [
          TableOfContentsEntry(title: 'Economy', chapterIndex: 1),
          TableOfContentsEntry(title: 'Solitude', chapterIndex: 4),
        ],
      );
      await pumpReader(tester, adapter);
      expect(find.text('Walden'), findsNothing);

      await tester.tapAt(pointInThird(tester, 1));
      await tester.pumpAndSettle();
      expect(find.text('Walden'), findsOneWidget);

      await tester.tap(find.byTooltip(ReaderScreen.contentsTooltip));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Solitude'));
      await tester.pumpAndSettle();

      expect(adapter.calls.last, 'chapter 4');
      expect(find.text('Solitude'), findsNothing);
    },
  );

  testWidgets('marks the chapter being read in the contents', (tester) async {
    final adapter = FakeReaderAdapter(
      tableOfContents: const [
        TableOfContentsEntry(title: 'Economy', chapterIndex: 1),
        TableOfContentsEntry(title: 'Solitude', chapterIndex: 4),
        TableOfContentsEntry(title: 'Visitors', chapterIndex: 5),
      ],
    );
    await pumpReader(tester, adapter);
    adapter.positionController.add(
      const Locator(
        bookId: 'walden',
        chapterIndex: 4,
        chapterProgression: 0.2,
        bookProgression: 0.4,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tapAt(pointInThird(tester, 1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(ReaderScreen.contentsTooltip));
    await tester.pumpAndSettle();

    final readingNowTile = find.ancestor(
      of: find.text(TableOfContentsSheet.currentChapterLabel),
      matching: find.byType(ListTile),
    );
    expect(
      find.descendant(of: readingNowTile, matching: find.text('Solitude')),
      findsOneWidget,
    );
    expect(tester.widget<ListTile>(readingNowTile).selected, isTrue);
    expect(find.text(TableOfContentsSheet.currentChapterLabel), findsOneWidget);
  });

  testWidgets('hides the contents button when a book has none', (tester) async {
    await pumpReader(tester, FakeReaderAdapter());

    await tester.tapAt(pointInThird(tester, 1));
    await tester.pumpAndSettle();

    expect(find.byTooltip(ReaderScreen.contentsTooltip), findsNothing);
  });

  testWidgets('explains when a book cannot be opened', (tester) async {
    await pumpReader(
      tester,
      FakeReaderAdapter(openFailure: const FormatException('broken')),
    );

    expect(find.text(ReaderScreen.openFailedMessage), findsOneWidget);
    expect(find.text('Walden'), findsOneWidget);
  });

  testWidgets('changes the theme and text size from the display sheet', (
    tester,
  ) async {
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.tapAt(pointInThird(tester, 1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(ReaderScreen.displayTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ReaderThemeChoice.evening.label));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Slider));
    await tester.drag(find.byType(Slider), const Offset(1000, 0));
    await tester.pumpAndSettle();

    expect(adapter.appliedSettings.last.themeChoice, ReaderThemeChoice.evening);
    expect(adapter.appliedThemes.last, ReaderTheme.evening);
    expect(
      adapter.appliedSettings.last.fontScale,
      ReaderSettingsForm.largestFontScale,
    );
    expect(
      settings.storedBookReaderSettings[book.id]!.fontScale,
      ReaderSettingsForm.largestFontScale,
    );
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
      Color(ReaderTheme.evening.backgroundColorValue),
    );
  });

  testWidgets('changes the font and page turning from the display sheet', (
    tester,
  ) async {
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.tapAt(pointInThird(tester, 1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(ReaderScreen.displayTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ReaderFont.original.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ReaderLayout.scrolled.label));
    await tester.pumpAndSettle();

    expect(adapter.appliedSettings.last.font, ReaderFont.original);
    expect(adapter.appliedSettings.last.layout, ReaderLayout.scrolled);
    expect(
      settings.storedBookReaderSettings[book.id]!.layout,
      ReaderLayout.scrolled,
    );
  });

  testWidgets('offers only the theme for a book with a fixed layout', (
    tester,
  ) async {
    final adapter = FakeFixedLayoutReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.tapAt(pointInThird(tester, 1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(ReaderScreen.displayTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ReaderThemeChoice.night.label));
    await tester.pumpAndSettle();

    expect(find.text(ReaderSettingsForm.themeHeading), findsOneWidget);
    expect(find.text(ReaderSettingsForm.fontHeading), findsNothing);
    expect(find.text(ReaderSettingsForm.layoutHeading), findsNothing);
    expect(find.text(ReaderSettingsForm.textSizeHeading), findsNothing);
    expect(find.text(ReaderSettingsForm.zoomHeading), findsNothing);
    expect(adapter.appliedThemes.last, ReaderTheme.night);
    expect(
      settings.storedBookReaderSettings[book.id]!.themeChoice,
      ReaderThemeChoice.night,
    );
  });

  testWidgets('offers theme, page turning and zoom for a zoomable book', (
    tester,
  ) async {
    final adapter = FakeZoomableReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.tapAt(pointInThird(tester, 2));
    await tester.tapAt(pointInThird(tester, 1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(ReaderScreen.displayTooltip));
    await tester.pumpAndSettle();

    expect(adapter.calls, ['open', 'next']);
    expect(find.text(ReaderSettingsForm.themeHeading), findsOneWidget);
    expect(find.text(ReaderSettingsForm.layoutHeading), findsOneWidget);
    expect(find.text(ReaderSettingsForm.zoomHeading), findsOneWidget);
    expect(find.text(ReaderSettingsForm.fontHeading), findsNothing);
    expect(find.text(ReaderSettingsForm.textSizeHeading), findsNothing);
  });

  testWidgets('shows the page within the chapter and the book percentage', (
    tester,
  ) async {
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    adapter.chapterPageController.add(const ChapterPage(number: 4, count: 12));
    await tester.pumpAndSettle();

    expect(find.text('Page 4 of 12'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
  });

  testWidgets('shows the time left in the book in the menu', (tester) async {
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);
    const timeLeftLabel = 'About 5 h left · 20 days at your goal';
    expect(find.text(timeLeftLabel), findsNothing);

    await tester.tapAt(pointInThird(tester, 1));
    await tester.pumpAndSettle();

    expect(find.text(timeLeftLabel), findsOneWidget);
  });

  testWidgets('changes chapter from the menu', (tester) async {
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.tapAt(pointInThird(tester, 1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(ReaderScreen.nextChapterTooltip));
    await tester.tap(find.byTooltip(ReaderScreen.previousChapterTooltip));

    expect(adapter.calls, ['open', 'chapter 1']);
  });

  group('goal reached', () {
    const goalReached = GoalReached(
      minutesReadToday: 185,
      progressGainedToday: 0.12,
      streakDays: 4,
    );
    const victoryLap = RewardSong(
      title: 'Victory Lap',
      filePath: '/songs/victory_lap.mp3',
    );

    Future<void> reachGoal(WidgetTester tester) async {
      goalCelebrations.reach(goalReached);
      await tester.pumpAndSettle();
    }

    testWidgets('shows today\'s reading, progress and streak', (tester) async {
      await pumpReader(tester, FakeReaderAdapter());

      await reachGoal(tester);

      expect(find.text(GoalReachedCard.title), findsOneWidget);
      expect(
        find.text('3 h 5 min today · 12% further · 4-day streak'),
        findsOneWidget,
      );
      expect(find.text(GoalReachedCard.playSongLabel), findsNothing);
    });

    testWidgets('plays the reward song only when asked, and stops it', (
      tester,
    ) async {
      rewardSongs.rewardSong = victoryLap;
      await pumpReader(tester, FakeReaderAdapter());
      await reachGoal(tester);
      expect(songPlayer.playedFilePaths, isEmpty);

      await tester.tap(find.text(GoalReachedCard.playSongLabel));
      await tester.pumpAndSettle();
      expect(songPlayer.playedFilePaths, [victoryLap.filePath]);

      await tester.tap(find.text(GoalReachedCard.stopSongLabel));
      await tester.pumpAndSettle();
      expect(songPlayer.stopCount, 1);
      expect(find.text(GoalReachedCard.playSongLabel), findsOneWidget);
    });

    testWidgets('keeps the song playing after the card is closed', (
      tester,
    ) async {
      rewardSongs.rewardSong = victoryLap;
      await pumpReader(tester, FakeReaderAdapter());
      await reachGoal(tester);
      await tester.tap(find.text(GoalReachedCard.playSongLabel));
      await tester.pumpAndSettle();

      await tester.tap(find.text(GoalReachedCard.closeLabel));
      await tester.pumpAndSettle();
      expect(find.text(GoalReachedCard.title), findsNothing);
      expect(songPlayer.stopCount, 0);

      await tester.tapAt(pointInThird(tester, 1));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(ReaderScreen.stopSongTooltip));
      await tester.pumpAndSettle();
      expect(songPlayer.stopCount, 1);
    });
  });
}
