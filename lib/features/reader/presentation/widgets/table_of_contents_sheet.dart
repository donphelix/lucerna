import 'package:material_ui/material_ui.dart';

import 'package:lucerna/formats/table_of_contents_entry.dart';

class TableOfContentsSheet extends StatelessWidget {
  const TableOfContentsSheet({
    super.key,
    required this.entries,
    required this.onChapterSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required List<TableOfContentsEntry> entries,
    required ValueChanged<int> onChapterSelected,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => TableOfContentsSheet(
      entries: entries,
      onChapterSelected: onChapterSelected,
    ),
  );

  final List<TableOfContentsEntry> entries;
  final ValueChanged<int> onChapterSelected;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      children: [
        for (final entry in entries)
          ListTile(
            title: Text(entry.title),
            onTap: () {
              Navigator.pop(context);
              onChapterSelected(entry.chapterIndex);
            },
          ),
      ],
    ),
  );
}
