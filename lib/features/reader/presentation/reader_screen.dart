import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/book.dart';
import 'package:lucerna/core/settings/reader_layout.dart';
import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/features/reader/presentation/reader_controller.dart';
import 'package:lucerna/features/reader/presentation/reader_state.dart';
import 'package:lucerna/features/reader/presentation/widgets/reader_display_sheet.dart';
import 'package:lucerna/features/reader/presentation/widgets/table_of_contents_sheet.dart';
import 'package:lucerna/formats/chapter_page.dart';
import 'package:lucerna/formats/reader_adapter.dart';

class ReaderScreen extends ConsumerWidget {
  const ReaderScreen({super.key, required this.book});

  static const contentsTooltip = 'Contents';
  static const displayTooltip = 'Display';
  static const openFailedMessage = 'Could not open this book.';

  static const _swipeVelocityThreshold = 200.0;
  static const _percent = 100;
  static const _progressLabelSpacing = 12.0;
  static const _footerPadding = EdgeInsets.fromLTRB(24, 4, 24, 8);
  static const _footerTextOpacity = 0.6;

  static String pageLabel(ChapterPage chapterPage) =>
      'Page ${chapterPage.number} of ${chapterPage.count}';

  static String percentLabel(double bookProgression) =>
      '${(bookProgression * _percent).round()}%';

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readerState = ref.watch(readerControllerProvider(book));
    final controller = ref.read(readerControllerProvider(book).notifier);
    final areBarsVisible =
        readerState.isMenuVisible || readerState.adapter == null;
    final pageColor = Color(readerState.settings.theme.backgroundColorValue);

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
                    title: book.title,
                    readerState: readerState,
                    onChapterSelected: controller.goToChapter,
                    onSettingsChanged: controller.updateSettings,
                  )
                : null,
            bottomNavigationBar: readerState.isMenuVisible
                ? _ReaderProgressBar(
                    bookProgression: readerState.bookProgression,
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
                      child: _PageWithTapZones(
                        adapter: adapter,
                        controller: controller,
                        letsPageScroll:
                            readerState.settings.layout ==
                            ReaderLayout.scrolled,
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
  });

  final String title;
  final ReaderState readerState;
  final ValueChanged<int> onChapterSelected;
  final ValueChanged<ReaderSettings> onSettingsChanged;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    title: Text(title),
    actions: [
      if (readerState.tableOfContents.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.list),
          tooltip: ReaderScreen.contentsTooltip,
          onPressed: () => TableOfContentsSheet.show(
            context,
            entries: readerState.tableOfContents,
            onChapterSelected: onChapterSelected,
          ),
        ),
      if (readerState.canRestyle)
        IconButton(
          icon: const Icon(Icons.text_fields),
          tooltip: ReaderScreen.displayTooltip,
          onPressed: () => ReaderDisplaySheet.show(
            context,
            initialSettings: readerState.settings,
            onSettingsChanged: onSettingsChanged,
          ),
        ),
    ],
  );
}

class _ReaderProgressBar extends StatelessWidget {
  const _ReaderProgressBar({required this.bookProgression});

  final double bookProgression;

  @override
  Widget build(BuildContext context) => BottomAppBar(
    child: Row(
      spacing: ReaderScreen._progressLabelSpacing,
      children: [
        Expanded(child: LinearProgressIndicator(value: bookProgression)),
        Text(ReaderScreen.percentLabel(bookProgression)),
      ],
    ),
  );
}

class _ReadingFooter extends StatelessWidget {
  const _ReadingFooter({required this.readerState});

  final ReaderState readerState;

  @override
  Widget build(BuildContext context) {
    final footerStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Color(readerState.settings.theme.textColorValue)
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
    required this.letsPageScroll,
  });

  final ReaderAdapter adapter;
  final ReaderController controller;
  final bool letsPageScroll;

  HitTestBehavior get _tapZoneBehavior =>
      letsPageScroll ? HitTestBehavior.translucent : HitTestBehavior.opaque;

  void _turnPageOnSwipe(DragEndDetails swipe) {
    final swipeVelocity = swipe.primaryVelocity ?? 0;
    if (swipeVelocity < -ReaderScreen._swipeVelocityThreshold) {
      controller.nextPage();
    } else if (swipeVelocity > ReaderScreen._swipeVelocityThreshold) {
      controller.previousPage();
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: adapter.buildView()),
      Positioned.fill(
        child: GestureDetector(
          behavior: _tapZoneBehavior,
          onHorizontalDragEnd: _turnPageOnSwipe,
          child: Row(
            children: [
              _TapZone(
                onTap: controller.previousPage,
                behavior: _tapZoneBehavior,
              ),
              _TapZone(
                onTap: controller.toggleMenu,
                behavior: _tapZoneBehavior,
              ),
              _TapZone(onTap: controller.nextPage, behavior: _tapZoneBehavior),
            ],
          ),
        ),
      ),
    ],
  );
}

class _TapZone extends StatelessWidget {
  const _TapZone({required this.onTap, required this.behavior});

  final VoidCallback onTap;
  final HitTestBehavior behavior;

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(behavior: behavior, onTap: onTap),
  );
}
