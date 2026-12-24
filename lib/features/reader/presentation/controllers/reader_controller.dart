import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/reward_song/interfaces/song_player.dart';
import 'package:lucerna/core/settings/logic/reader_theme_schedule.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';
import 'package:lucerna/features/reader/data/services/reader_events.dart';
import 'package:lucerna/features/reader/domain/models/goal_reached.dart';
import 'package:lucerna/features/reader/domain/models/reader_event.dart';
import 'package:lucerna/features/reader/presentation/controllers/reader_state.dart';
import 'package:lucerna/features/reader/presentation/controllers/wheel_page_turner.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/formats/format_providers.dart';
import 'package:lucerna/formats/interfaces/has_page_numbers.dart';
import 'package:lucerna/formats/interfaces/has_table_of_contents.dart';
import 'package:lucerna/formats/interfaces/layout_changeable.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';
import 'package:lucerna/formats/interfaces/reports_page_clicks.dart';
import 'package:lucerna/formats/interfaces/reports_wheel_scrolls.dart';
import 'package:lucerna/formats/interfaces/restylable.dart';
import 'package:lucerna/formats/interfaces/themable.dart';
import 'package:lucerna/formats/interfaces/zoomable.dart';
import 'package:lucerna/formats/models/chapter_page.dart';
import 'package:lucerna/formats/models/locator.dart';
import 'package:lucerna/formats/models/wheel_scroll.dart';

final readerControllerProvider = NotifierProvider.autoDispose
    .family<ReaderController, ReaderState, Book>(ReaderController.new);

class ReaderController extends Notifier<ReaderState> {
  ReaderController(this.book);

  static const scrollingTouchWindow = Duration(seconds: 3);
  static const _previousPageZoneEnd = 1 / 3;
  static const _nextPageZoneStart = 2 / 3;

  final Book book;
  final _wheelPageTurner = WheelPageTurner();

  late ReaderEvents _readerEvents;
  ReaderAdapter? _adapter;
  StreamSubscription<Locator>? _positionSubscription;
  StreamSubscription<ChapterPage>? _chapterPageSubscription;
  StreamSubscription<double>? _clickSubscription;
  StreamSubscription<WheelScroll>? _wheelScrollSubscription;
  StreamSubscription<void>? _appShownSubscription;
  StreamSubscription<void>? _appHiddenSubscription;
  StreamSubscription<GoalReached>? _goalReachedSubscription;
  StreamSubscription<bool>? _songPlayingSubscription;
  SongPlayer? _songPlayerInUse;
  Timer? _themeChangeTimer;
  bool _isMenuShownForChapterEnd = false;
  bool _hasRequestedPageTurn = false;
  DateTime? _pageLastTouchedAt;

  @override
  ReaderState build() {
    _readerEvents = ref.read(readerEventsProvider);
    ref.onDispose(_release);
    unawaited(_open());
    return const ReaderState();
  }

  void nextPage() {
    _hasRequestedPageTurn = true;
    unawaited(_adapter?.nextPage());
  }

  void notePageTouched() => _pageLastTouchedAt = ref.read(clockProvider)();

  void previousPage() => unawaited(_adapter?.previousPage());

  void toggleMenu() {
    _isMenuShownForChapterEnd = false;
    state = state.copyWith(isMenuVisible: !state.isMenuVisible);
  }

  void dismissGoalReached() => state = state.copyWith(clearGoalReached: true);

  Future<void> playRewardSong() async {
    final rewardSong = state.rewardSong;
    if (rewardSong == null) {
      return;
    }
    await ref.read(songPlayerProvider).play(rewardSong.filePath);
  }

  Future<void> stopRewardSong() => ref.read(songPlayerProvider).stop();

  void goToChapter(int chapterIndex) {
    _jumpToChapter(chapterIndex);
    state = state.copyWith(isMenuVisible: false);
  }

  void nextChapter() {
    final isFinishingChapter = state.chapterPage?.isLastInChapter ?? false;
    if (isFinishingChapter) {
      _hasRequestedPageTurn = true;
      _openChapter(state.chapterIndex + 1);
    } else {
      _jumpToChapter(state.chapterIndex + 1);
    }
  }

  void previousChapter() => _jumpToChapter(state.chapterIndex - 1);

  void _jumpToChapter(int chapterIndex) {
    _hasRequestedPageTurn = false;
    _openChapter(chapterIndex);
  }

  void _openChapter(int chapterIndex) {
    if (_adapter case final HasTableOfContents bookWithContents) {
      unawaited(bookWithContents.goToChapter(chapterIndex));
    }
  }

  Future<void> updateSettings(ReaderSettings settings) async {
    final theme = _themeNow(settings);
    state = state.copyWith(settings: settings, theme: theme);
    _scheduleThemeChange();
    _hasRequestedPageTurn = false;
    await _styleBook(_adapter, settings, theme);
    await _rememberForThisBook(settings);
  }

  static Future<void> _styleBook(
    ReaderAdapter? adapter,
    ReaderSettings settings,
    ReaderTheme theme,
  ) async {
    if (adapter case final Themable themableBook) {
      await themableBook.applyTheme(theme);
    }
    if (adapter case final Restylable restylableBook) {
      await restylableBook.applySettings(settings);
    }
    if (adapter case final LayoutChangeable layoutChangeableBook) {
      await layoutChangeableBook.applyLayout(settings.layout);
    }
    if (adapter case final Zoomable zoomableBook) {
      await zoomableBook.zoomTo(settings.zoom);
    }
  }

  Future<void> _rememberForThisBook(ReaderSettings settings) {
    final settingsRepository = ref.read(settingsRepositoryProvider);
    return settings == state.defaultSettings
        ? settingsRepository.clearBookReaderSettings(book.id)
        : settingsRepository.saveBookReaderSettings(book.id, settings);
  }

  ReaderThemeSchedule get _themeSchedule =>
      ReaderThemeSchedule(state.themeTimes);

  ReaderTheme _themeNow(ReaderSettings settings) =>
      _themeSchedule.themeFor(settings.themeChoice, ref.read(clockProvider)());

  void _scheduleThemeChange() {
    _themeChangeTimer?.cancel();
    if (!state.settings.themeChoice.followsTimeOfDay) {
      return;
    }
    final now = ref.read(clockProvider)();
    _themeChangeTimer = Timer(
      _themeSchedule.nextChangeAfter(now).difference(now),
      _refreshTheme,
    );
  }

  void _refreshTheme() {
    if (!ref.mounted) {
      return;
    }
    final theme = _themeNow(state.settings);
    if (theme != state.theme) {
      state = state.copyWith(theme: theme);
      if (_adapter case final Themable themableBook) {
        _hasRequestedPageTurn = false;
        unawaited(themableBook.applyTheme(theme));
      }
    }
    _scheduleThemeChange();
  }

  Future<void> _open() async {
    final settingsRepository = ref.read(settingsRepositoryProvider);
    final progressRepository = ref.read(progressRepositoryProvider);
    ReaderAdapter? openingAdapter;
    ReaderSettings settings;
    ReaderSettings defaultSettings;
    Locator? savedLocator;
    try {
      openingAdapter = ref
          .read(formatRegistryProvider)
          .byFormatId(book.formatId)
          .createAdapter();
      defaultSettings = await settingsRepository.readerSettings();
      settings =
          await settingsRepository.bookReaderSettings(book.id) ??
          defaultSettings;
      savedLocator = await progressRepository.findByBookId(book.id);
      final ThemeTimes themeTimes = await settingsRepository.themeTimes();
      if (!ref.mounted) {
        await openingAdapter.close();
        return;
      }
      state = state.copyWith(themeTimes: themeTimes);
      await _styleBook(openingAdapter, settings, _themeNow(settings));
      await openingAdapter.open(book, startAt: savedLocator);
    } on Exception catch (openFailure) {
      await openingAdapter?.close();
      if (ref.mounted) {
        state = state.copyWith(openFailure: openFailure);
      }
      return;
    }
    if (!ref.mounted) {
      await openingAdapter.close();
      return;
    }
    _adapter = openingAdapter;
    _positionSubscription = openingAdapter.positionChanges.listen(
      _onPositionChanged,
    );
    if (openingAdapter case final HasPageNumbers bookWithPageNumbers) {
      _chapterPageSubscription = bookWithPageNumbers.chapterPageChanges.listen(
        _onChapterPageChanged,
      );
    }
    if (openingAdapter case final ReportsPageClicks bookReportingClicks) {
      _clickSubscription = bookReportingClicks.clicksAcrossPage.listen(
        _onPageClicked,
      );
    }
    if (openingAdapter case final ReportsWheelScrolls bookReportingWheel) {
      _wheelScrollSubscription = bookReportingWheel.wheelScrolls.listen(
        _onWheelScrolled,
      );
    }
    _readerEvents.emit(BookOpened(book.id));
    state = state.copyWith(
      adapter: openingAdapter,
      settings: settings,
      defaultSettings: defaultSettings,
      theme: _themeNow(settings),
      bookProgression: savedLocator?.bookProgression,
      chapterIndex: savedLocator?.chapterIndex,
    );
    _scheduleThemeChange();
    _appShownSubscription = ref
        .read(appShownProvider)
        .listen((_) => _refreshTheme());
    _listenForGoalReached();
  }

  void _listenForGoalReached() {
    _goalReachedSubscription = ref
        .read(goalCelebrationsProvider)
        .goalsReached
        .listen((goalReached) => unawaited(_offerReward(goalReached)));
  }

  Future<void> _offerReward(GoalReached goalReached) async {
    final rewardSong = await ref.read(rewardSongLibraryProvider).current();
    if (!ref.mounted) {
      return;
    }
    state = state.copyWith(goalReached: goalReached, rewardSong: rewardSong);
    final songPlayer = ref.read(songPlayerProvider);
    _songPlayerInUse = songPlayer;
    _songPlayingSubscription ??= songPlayer.isPlayingChanges.listen(
      _onSongPlayingChanged,
    );
    _appHiddenSubscription ??= ref
        .read(appHiddenProvider)
        .listen((_) => unawaited(stopRewardSong()));
  }

  void _onPageClicked(double fractionAcross) {
    notePageTouched();
    if (fractionAcross < _previousPageZoneEnd) {
      previousPage();
    } else if (fractionAcross < _nextPageZoneStart) {
      toggleMenu();
    } else {
      nextPage();
    }
  }

  void _onWheelScrolled(WheelScroll wheelScroll) {
    notePageTouched();
    final WheelPageTurn pageTurn = _wheelPageTurner.turnFor(
      wheelScroll.forwardDistance,
      ref.read(clockProvider)(),
    );
    if (wheelScroll.movesPage) {
      return;
    }
    switch (pageTurn) {
      case WheelPageTurn.next:
        nextPage();
      case WheelPageTurn.previous:
        previousPage();
      case WheelPageTurn.none:
        break;
    }
  }

  void _onSongPlayingChanged(bool isSongPlaying) {
    if (ref.mounted) {
      state = state.copyWith(isSongPlaying: isSongPlaying);
    }
  }

  void _onChapterPageChanged(ChapterPage chapterPage) {
    final wasAtChapterEnd = state.chapterPage?.isLastInChapter ?? false;
    final isAtChapterEnd = chapterPage.isLastInChapter;
    if (isAtChapterEnd && !wasAtChapterEnd && !state.isMenuVisible) {
      _isMenuShownForChapterEnd = true;
      state = state.copyWith(chapterPage: chapterPage, isMenuVisible: true);
    } else if (!isAtChapterEnd && _isMenuShownForChapterEnd) {
      _isMenuShownForChapterEnd = false;
      state = state.copyWith(chapterPage: chapterPage, isMenuVisible: false);
    } else {
      state = state.copyWith(chapterPage: chapterPage);
    }
  }

  void _onPositionChanged(Locator locator) {
    state = state.copyWith(
      bookProgression: locator.bookProgression,
      chapterIndex: locator.chapterIndex,
    );
    final isMovedByReading = _hasRequestedPageTurn || _isMovingByTouch();
    _hasRequestedPageTurn = false;
    _readerEvents.emit(PositionChanged(locator, isJump: !isMovedByReading));
  }

  bool _isMovingByTouch() {
    final pageLastTouchedAt = _pageLastTouchedAt;
    if (!state.isPageMovedByTouch || pageLastTouchedAt == null) {
      return false;
    }
    final timeSinceTouch = ref
        .read(clockProvider)()
        .difference(pageLastTouchedAt);
    return timeSinceTouch <= scrollingTouchWindow;
  }

  void _stopSongStartedHere() {
    unawaited(_songPlayingSubscription?.cancel());
    unawaited(_appHiddenSubscription?.cancel());
    final songPlayer = _songPlayerInUse;
    if (songPlayer != null) {
      unawaited(songPlayer.stop());
    }
  }

  void _release() {
    unawaited(_positionSubscription?.cancel());
    unawaited(_chapterPageSubscription?.cancel());
    unawaited(_clickSubscription?.cancel());
    unawaited(_wheelScrollSubscription?.cancel());
    unawaited(_appShownSubscription?.cancel());
    unawaited(_goalReachedSubscription?.cancel());
    _themeChangeTimer?.cancel();
    _stopSongStartedHere();
    final adapter = _adapter;
    if (adapter == null) {
      return;
    }
    _readerEvents.emit(BookClosed(book.id));
    unawaited(adapter.close());
  }
}
