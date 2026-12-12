import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/features/reader/domain/models/time_left.dart';
import 'package:lucerna/features/reader/presentation/controllers/reader_controller.dart';
import 'package:lucerna/features/reader/presentation/controllers/reader_state.dart';
import 'package:lucerna/features/reader/presentation/widgets/goal_reached_card.dart';
import 'package:lucerna/features/reader/presentation/widgets/reader_display_sheet.dart';
import 'package:lucerna/features/reader/presentation/widgets/table_of_contents_sheet.dart';
import 'package:lucerna/features/reader/presentation/widgets/time_left_label.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/formats/interfaces/reader_adapter.dart';
import 'package:lucerna/formats/models/chapter_page.dart';

class ReaderScreen extends ConsumerWidget {
  const ReaderScreen({super.key, required this.book});

  static const contentsTooltip = 'Contents';
  static const displayTooltip = 'Display';
  static const stopSongTooltip = 'Stop song';
  static const previousChapterTooltip = 'Previous chapter';
  static const nextChapterTooltip = 'Next chapter';
  static const openFailedMessage = 'Could not open this book.';

  static const _swipeVelocityThreshold = 200.0;
  static const _percent = 100;
  static const _progressLabelSpacing = 12.0;
  static const _footerPadding = EdgeInsets.fromLTRB(24, 4, 24, 8);
  static const _footerTextOpacity = 0.6;
  static const _timeLeftSpacing = 4.0;
  static const _menuBarHeightWithTimeLeft = 100.0;

  static String pageLabel(ChapterPage chapterPage) =>
      'Page ${chapterPage.number} of ${chapterPage.count}';

  static String percentLabel(double bookProgression) =>
      '${(bookProgression * _percent).round()}%';

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readerState = ref.watch(readerControllerProvider(book));
    final controller = ref.read(readerControllerProvider(book).notifier);
    final timeLeft = ref
        .watch(timeLeftEstimatorProvider)
        .value
        ?.timeLeftAt(readerState.bookProgression);
    final areBarsVisible =
        readerState.isMenuVisible || readerState.adapter == null;
    final pageColor = Color(readerState.theme.backgroundColorValue);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _systemBarsStyleOver(pageColor),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowRight):
              controller.nextPage,
          const SingleActivator(LogicalKeyboardKey.arrowLeft):
              controller.previousPage,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: pageColor,
            extendBodyBehindAppBar: true,
            extendBody: true,
            appBar: areBarsVisible
                ? _ReaderTopBar(
                    title: readerState.currentChapterTitle ?? book.title,
                    readerState: readerState,
                    onChapterSelected: controller.goToChapter,
                    onSettingsChanged: controller.updateSettings,
                    onStopSong: controller.stopRewardSong,
                  )
                : null,
            bottomNavigationBar: readerState.isMenuVisible
                ? _ReaderProgressBar(
                    readerState: readerState,
                    timeLeft: timeLeft,
                    onPreviousChapter: controller.previousChapter,
                    onNextChapter: controller.nextChapter,
                  )
                : null,
            body: Padding(
              padding: MediaQuery.paddingOf(context),
              child: switch (readerState) {
                ReaderState(openFailure: final _?) => const Center(
                  child: Text(openFailedMessage),
                ),
                ReaderState(adapter: final adapter?) => Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: _PageWithTapZones(
                              adapter: adapter,
                              controller: controller,
                              isPageMovedByTouch:
                                  readerState.isPageMovedByTouch,
                            ),
                          ),
                          if (readerState.goalReached case final goalReached?)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: GoalReachedCard(
                                goalReached: goalReached,
                                theme: readerState.theme,
                                hasRewardSong: readerState.rewardSong != null,
                                isSongPlaying: readerState.isSongPlaying,
                                onPlaySong: controller.playRewardSong,
                                onStopSong: controller.stopRewardSong,
                                onClose: controller.dismissGoalReached,
                              ),
                            ),
                        ],
                      ),
                    ),
                    _ReadingFooter(readerState: readerState),
                  ],
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ),
        ),
      ),
    );
  }

  SystemUiOverlayStyle _systemBarsStyleOver(Color pageColor) {
    final iconBrightness =
        ThemeData.estimateBrightnessForColor(pageColor) == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: iconBrightness,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: iconBrightness,
    );
  }
}

class _ReaderTopBar extends StatelessWidget implements PreferredSizeWidget {
  const _ReaderTopBar({
    required this.title,
    required this.readerState,
    required this.onChapterSelected,
    required this.onSettingsChanged,
    required this.onStopSong,
  });

  final String title;
  final ReaderState readerState;
  final ValueChanged<int> onChapterSelected;
  final ValueChanged<ReaderSettings> onSettingsChanged;
  final VoidCallback onStopSong;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    backgroundColor: Color(readerState.theme.backgroundColorValue),
    foregroundColor: Color(readerState.theme.textColorValue),
    surfaceTintColor: Colors.transparent,
    shape: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
    centerTitle: true,
    titleTextStyle: Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: Color(readerState.theme.textColorValue)),
    title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
    actions: [
      if (readerState.isSongPlaying)
        IconButton(
          icon: const Icon(Icons.music_off),
          tooltip: ReaderScreen.stopSongTooltip,
          onPressed: onStopSong,
        ),
      if (readerState.tableOfContents.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.list),
          tooltip: ReaderScreen.contentsTooltip,
          onPressed: () => TableOfContentsSheet.show(
            context,
            entries: readerState.tableOfContents,
            currentEntry: readerState.currentChapterEntry,
            onChapterSelected: onChapterSelected,
          ),
        ),
      if (readerState.hasDisplaySettings)
        IconButton(
          icon: const Icon(Icons.text_fields),
          tooltip: ReaderScreen.displayTooltip,
          onPressed: () => ReaderDisplaySheet.show(
            context,
            initialSettings: readerState.settings,
            defaultSettings: readerState.defaultSettings,
            themeTimes: readerState.themeTimes,
            showsTextSettings: readerState.canRestyle,
            showsLayout: readerState.canChangeLayout,
            showsZoom: readerState.canZoom,
            onSettingsChanged: onSettingsChanged,
          ),
        ),
    ],
  );
}

class _ReaderProgressBar extends StatelessWidget {
  const _ReaderProgressBar({
    required this.readerState,
    required this.timeLeft,
    required this.onPreviousChapter,
    required this.onNextChapter,
  });

  final ReaderState readerState;
  final TimeLeft? timeLeft;
  final VoidCallback onPreviousChapter;
  final VoidCallback onNextChapter;

  @override
  Widget build(BuildContext context) {
    final bookProgression = readerState.bookProgression;
    final textColor = Color(readerState.theme.textColorValue);
    return BottomAppBar(
      color: Color(readerState.theme.backgroundColorValue),
      surfaceTintColor: Colors.transparent,
      height: timeLeft == null ? null : ReaderScreen._menuBarHeightWithTimeLeft,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: ReaderScreen._timeLeftSpacing,
        children: [
          Row(
            spacing: ReaderScreen._progressLabelSpacing,
            children: [
              if (readerState.canChangeChapter)
                IconButton.outlined(
                  icon: const Icon(Icons.chevron_left),
                  color: textColor,
                  tooltip: ReaderScreen.previousChapterTooltip,
                  onPressed: readerState.chapterIndex > 0
                      ? onPreviousChapter
                      : null,
                ),
              Expanded(child: LinearProgressIndicator(value: bookProgression)),
              Text(
                ReaderScreen.percentLabel(bookProgression),
                style: TextStyle(color: textColor),
              ),
              if (readerState.canChangeChapter)
                IconButton.outlined(
                  icon: const Icon(Icons.chevron_right),
                  color: textColor,
                  tooltip: ReaderScreen.nextChapterTooltip,
                  onPressed: onNextChapter,
                ),
            ],
          ),
          if (timeLeft case final timeLeft?)
            Text(
              TimeLeftLabel.of(timeLeft),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: textColor),
            ),
        ],
      ),
    );
  }
}

class _ReadingFooter extends StatelessWidget {
  const _ReadingFooter({required this.readerState});

  final ReaderState readerState;

  @override
  Widget build(BuildContext context) {
    final footerStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Color(readerState.theme.textColorValue)
          .withValues(alpha: ReaderScreen._footerTextOpacity),
    );
    final chapterPage = readerState.chapterPage;
    return Padding(
      padding: ReaderScreen._footerPadding,
      child: DefaultTextStyle.merge(
        style: footerStyle,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              chapterPage == null ? '' : ReaderScreen.pageLabel(chapterPage),
            ),
            Text(ReaderScreen.percentLabel(readerState.bookProgression)),
          ],
        ),
      ),
    );
  }
}

class _PageWithTapZones extends StatelessWidget {
  const _PageWithTapZones({
    required this.adapter,
    required this.controller,
    required this.isPageMovedByTouch,
  });

  final ReaderAdapter adapter;
  final ReaderController controller;
  final bool isPageMovedByTouch;

  @override
  Widget build(BuildContext context) {
    final tapActions = [
      controller.previousPage,
      controller.toggleMenu,
      controller.nextPage,
    ];
    return Listener(
      onPointerDown: (_) => controller.notePageTouched(),
      onPointerMove: (_) => controller.notePageTouched(),
      onPointerUp: (_) => controller.notePageTouched(),
      child: Stack(
        children: [
          Positioned.fill(child: adapter.buildView()),
          Positioned.fill(
            child: isPageMovedByTouch
                ? _ScrollingTapZones(tapActions: tapActions)
                : _PagedTapZones(
                    tapActions: tapActions,
                    onSwipeToNext: controller.nextPage,
                    onSwipeToPrevious: controller.previousPage,
                  ),
          ),
        ],
      ),
    );
  }
}

class _PagedTapZones extends StatelessWidget {
  const _PagedTapZones({
    required this.tapActions,
    required this.onSwipeToNext,
    required this.onSwipeToPrevious,
  });

  final List<VoidCallback> tapActions;
  final VoidCallback onSwipeToNext;
  final VoidCallback onSwipeToPrevious;

  void _turnPageOnSwipe(DragEndDetails swipe) {
    final swipeVelocity = swipe.primaryVelocity ?? 0;
    if (swipeVelocity < -ReaderScreen._swipeVelocityThreshold) {
      onSwipeToNext();
    } else if (swipeVelocity > ReaderScreen._swipeVelocityThreshold) {
      onSwipeToPrevious();
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onHorizontalDragEnd: _turnPageOnSwipe,
    child: Row(
      children: [
        for (final tapAction in tapActions)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: tapAction,
            ),
          ),
      ],
    ),
  );
}

class _ScrollingTapZones extends StatefulWidget {
  const _ScrollingTapZones({required this.tapActions});

  final List<VoidCallback> tapActions;

  @override
  State<_ScrollingTapZones> createState() => _ScrollingTapZonesState();
}

class _ScrollingTapZonesState extends State<_ScrollingTapZones> {
  static const _longestTap = Duration(milliseconds: 300);

  PointerDownEvent? _touchStart;

  void _rememberTouchStart(PointerDownEvent touch) => _touchStart = touch;

  void _forgetTouchStart(PointerCancelEvent cancelledTouch) =>
      _touchStart = null;

  void _handleTouchEnd(PointerUpEvent touchEnd) {
    final touchStart = _touchStart;
    _touchStart = null;
    final zoneWidth = (context.size?.width ?? 0) / widget.tapActions.length;
    if (touchStart == null || zoneWidth <= 0) {
      return;
    }
    if (!_isTap(touchStart, touchEnd)) {
      return;
    }
    final tapZoneIndex = (touchEnd.localPosition.dx / zoneWidth).floor().clamp(
      0,
      widget.tapActions.length - 1,
    );
    widget.tapActions[tapZoneIndex]();
  }

  bool _isTap(PointerDownEvent touchStart, PointerUpEvent touchEnd) {
    final distance = (touchEnd.position - touchStart.position).distance;
    final duration = touchEnd.timeStamp - touchStart.timeStamp;
    return distance < kTouchSlop && duration < _longestTap;
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _rememberTouchStart,
    onPointerUp: _handleTouchEnd,
    onPointerCancel: _forgetTouchStart,
  );
}
