import 'package:lucerna/formats/table_of_contents_entry.dart';

abstract interface class HasTableOfContents {
  List<TableOfContentsEntry> get tableOfContents;

  Future<void> goToChapter(int chapterIndex);
}
