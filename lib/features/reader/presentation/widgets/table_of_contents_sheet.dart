import 'package:material_ui/material_ui.dart';

import 'package:lucerna/formats/models/table_of_contents_entry.dart';

class TableOfContentsSheet extends StatefulWidget {
  const TableOfContentsSheet({
    super.key,
    required this.entries,
    required this.currentEntry,
    required this.onChapterSelected,
  });

  static const currentChapterLabel = 'Reading now';

  static Future<void> show(
    BuildContext context, {
    required List<TableOfContentsEntry> entries,
    required TableOfContentsEntry? currentEntry,
    required ValueChanged<int> onChapterSelected,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => TableOfContentsSheet(
      entries: entries,
      currentEntry: currentEntry,
      onChapterSelected: onChapterSelected,
    ),
  );

  final List<TableOfContentsEntry> entries;
  final TableOfContentsEntry? currentEntry;
  final ValueChanged<int> onChapterSelected;

  @override
  State<TableOfContentsSheet> createState() => _TableOfContentsSheetState();
}

class _TableOfContentsSheetState extends State<TableOfContentsSheet> {
  static const _centred = 0.5;

  final _currentEntryKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToCurrentEntry(),
    );
  }

  void _scrollToCurrentEntry() {
    final currentEntryContext = _currentEntryKey.currentContext;
    if (currentEntryContext == null) {
      return;
    }
    Scrollable.ensureVisible(currentEntryContext, alignment: _centred);
  }

  void _openChapter(TableOfContentsEntry entry) {
    Navigator.pop(context);
    widget.onChapterSelected(entry.chapterIndex);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            for (final entry in widget.entries)
              if (identical(entry, widget.currentEntry))
                ListTile(
                  key: _currentEntryKey,
                  selected: true,
                  selectedTileColor: colorScheme.secondaryContainer,
                  selectedColor: colorScheme.onSecondaryContainer,
                  leading: const Icon(Icons.bookmark),
                  title: Text(
                    entry.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    TableOfContentsSheet.currentChapterLabel,
                  ),
                  onTap: () => _openChapter(entry),
                )
              else
                ListTile(
                  leading: const Icon(Icons.bookmark_outline),
                  title: Text(entry.title),
                  onTap: () => _openChapter(entry),
                ),
          ],
        ),
      ),
    );
  }
}
