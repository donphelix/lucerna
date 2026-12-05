import 'package:lucerna/formats/models/chapter_page.dart';

abstract interface class HasPageNumbers {
  Stream<ChapterPage> get chapterPageChanges;
}
