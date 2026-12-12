import 'package:lucerna/core/reward_song/models/reward_song.dart';
import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';
import 'package:lucerna/features/reader/domain/models/goal_reached.dart';
import 'package:lucerna/formats/interfaces/has_table_of_contents.dart';
import 'package:lucerna/formats/interfaces/layout_changeable.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';
import 'package:lucerna/formats/interfaces/restylable.dart';
import 'package:lucerna/formats/interfaces/themable.dart';
import 'package:lucerna/formats/interfaces/zoomable.dart';
import 'package:lucerna/formats/models/chapter_page.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';

class ReaderState {
  const ReaderState({
    this.adapter,
    this.settings = const ReaderSettings(),
    this.defaultSettings = const ReaderSettings(),
    this.theme = ReaderTheme.day,
    this.themeTimes = const ThemeTimes(),
    this.bookProgression = 0,
    this.isMenuVisible = false,
    this.openFailure,
    this.chapterPage,
    this.chapterIndex = 0,
    this.goalReached,
    this.rewardSong,
    this.isSongPlaying = false,
  });

  final ReaderAdapter? adapter;
  final ReaderSettings settings;
  final ReaderSettings defaultSettings;
  final ReaderTheme theme;
  final ThemeTimes themeTimes;
  final double bookProgression;
  final bool isMenuVisible;
  final Object? openFailure;
  final ChapterPage? chapterPage;
  final int chapterIndex;
  final GoalReached? goalReached;
  final RewardSong? rewardSong;
  final bool isSongPlaying;

  bool get isOpening => adapter == null && openFailure == null;

  bool get canChangeTheme => adapter is Themable;

  bool get canRestyle => adapter is Restylable;

  bool get canChangeLayout => canRestyle || adapter is LayoutChangeable;

  bool get canZoom => adapter is Zoomable;

  bool get hasDisplaySettings =>
      canChangeTheme || canRestyle || canChangeLayout || canZoom;

  bool get isPageMovedByTouch =>
      settings.layout == ReaderLayout.scrolled || canZoom;

  List<TableOfContentsEntry> get tableOfContents => switch (adapter) {
    final HasTableOfContents bookWithContents =>
      bookWithContents.tableOfContents,
    _ => const [],
  };

  bool get canChangeChapter => adapter is HasTableOfContents;

  TableOfContentsEntry? get currentChapterEntry => tableOfContents
      .where((entry) => entry.chapterIndex <= chapterIndex)
      .lastOrNull;

  String? get currentChapterTitle => currentChapterEntry?.title;

  ReaderState copyWith({
    ReaderAdapter? adapter,
    ReaderSettings? settings,
    ReaderSettings? defaultSettings,
    ReaderTheme? theme,
    ThemeTimes? themeTimes,
    double? bookProgression,
    bool? isMenuVisible,
    Object? openFailure,
    ChapterPage? chapterPage,
    int? chapterIndex,
    GoalReached? goalReached,
    bool clearGoalReached = false,
    RewardSong? rewardSong,
    bool? isSongPlaying,
  }) => ReaderState(
    adapter: adapter ?? this.adapter,
    settings: settings ?? this.settings,
    defaultSettings: defaultSettings ?? this.defaultSettings,
    theme: theme ?? this.theme,
    themeTimes: themeTimes ?? this.themeTimes,
    bookProgression: bookProgression ?? this.bookProgression,
    isMenuVisible: isMenuVisible ?? this.isMenuVisible,
    openFailure: openFailure ?? this.openFailure,
    chapterPage: chapterPage ?? this.chapterPage,
    chapterIndex: chapterIndex ?? this.chapterIndex,
    goalReached: clearGoalReached ? null : goalReached ?? this.goalReached,
    rewardSong: rewardSong ?? this.rewardSong,
    isSongPlaying: isSongPlaying ?? this.isSongPlaying,
  );
}
