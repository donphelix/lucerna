import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/book.dart';
import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/features/reader/presentation/reader_controller.dart';
import 'package:lucerna/features/reader/presentation/reader_state.dart';
import 'package:lucerna/features/reader/presentation/widgets/reader_display_sheet.dart';
import 'package:lucerna/features/reader/presentation/widgets/table_of_contents_sheet.dart';
import 'package:lucerna/formats/reader_adapter.dart';

class ReaderScreen extends ConsumerWidget {
  const ReaderScreen({super.key, required this.book});

  static const contentsTooltip = 'Contents';
  static const displayTooltip = 'Display';
  static const openFailedMessage = 'Could not open this book.';

  static const _swipeVelocityThreshold = 200.0;
  static const _percent = 100;
  static const _progressLabelSpacing = 12.0;

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readerState = ref.watch(readerControllerProvider(book));
    final controller = ref.read(readerControllerProvider(book).notifier);
    final areBarsVisible =
        readerState.isMenuVisible || readerState.adapter == null;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight):
            controller.nextPage,
        const SingleActivator(LogicalKeyboardKey.arrowLeft):
            controller.previousPage,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Color(
            readerState.settings.theme.backgroundColorValue,
          ),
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
              ? _ReaderProgressBar(bookProgression: readerState.bookProgression)
              : null,
          body: Padding(
            padding: MediaQuery.paddingOf(context),
            child: switch (readerState) {
              ReaderState(openFailure: final _?) => const Center(
                child: Text(openFailedMessage),
              ),
              ReaderState(adapter: final adapter?) => _PageWithTapZones(
                adapter: adapter,
                controller: controller,
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ),
      ),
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
        Text('${(bookProgression * ReaderScreen._percent).round()}%'),
      ],
    ),
  );
}

class _PageWithTapZones extends StatelessWidget {
  const _PageWithTapZones({required this.adapter, required this.controller});

  final ReaderAdapter adapter;
  final ReaderController controller;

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
          onHorizontalDragEnd: _turnPageOnSwipe,
          child: Row(
            children: [
              _TapZone(onTap: controller.previousPage),
              _TapZone(onTap: controller.toggleMenu),
              _TapZone(onTap: controller.nextPage),
            ],
          ),
        ),
      ),
    ],
  );
}

class _TapZone extends StatelessWidget {
  const _TapZone({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap),
  );
}
