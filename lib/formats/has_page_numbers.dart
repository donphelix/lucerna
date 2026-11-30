import 'package:lucerna/formats/chapter_page.dart';

abstract interface class HasPageNumbers {
  Stream<ChapterPage> get chapterPageChanges;
}
