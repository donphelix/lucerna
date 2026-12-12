import 'package:lucerna/formats/docx/models/docx_block.dart';
import 'package:lucerna/formats/docx/models/docx_chapter_content.dart';

abstract final class DocxChapterSplitter {
  static const wordsPerUntitledChapter = 3000;

  static final List<bool Function(DocxBlock block)> _chapterStartsByPreference =
      [
        (block) => block.headingLevel == 1,
        (block) => block.isTitle,
        (block) => block.headingLevel == 2,
      ];

  static List<DocxChapterContent> split(List<DocxBlock> blocks) {
    for (final bool Function(DocxBlock block) startsChapter
        in _chapterStartsByPreference) {
      if (blocks.any(startsChapter)) {
        return _splitAtHeadings(blocks, startsChapter);
      }
    }
    return _splitByLength(blocks);
  }

  static List<DocxChapterContent> _splitAtHeadings(
    List<DocxBlock> blocks,
    bool Function(DocxBlock block) startsChapter,
  ) {
    final List<DocxChapterContent> chapters = [];
    List<DocxBlock> chapterBlocks = [];
    DocxBlock? chapterHeading;
    for (final DocxBlock block in blocks) {
      if (startsChapter(block)) {
        if (chapterHeading != null) {
          chapters.add(_chapterOf(chapterHeading, chapterBlocks));
          chapterBlocks = [];
        }
        chapterHeading = block;
      }
      chapterBlocks.add(block);
    }
    chapters.add(_chapterOf(chapterHeading, chapterBlocks));
    return chapters;
  }

  static DocxChapterContent _chapterOf(
    DocxBlock? heading,
    List<DocxBlock> blocks,
  ) => DocxChapterContent(
    title: heading != null && heading.hasText ? heading.text : null,
    blocks: blocks,
  );

  static List<DocxChapterContent> _splitByLength(List<DocxBlock> blocks) {
    final List<DocxChapterContent> chapters = [];
    List<DocxBlock> chapterBlocks = [];
    int chapterWordCount = 0;
    for (final DocxBlock block in blocks) {
      chapterBlocks.add(block);
      chapterWordCount += block.wordCount;
      if (chapterWordCount >= wordsPerUntitledChapter) {
        chapters.add(DocxChapterContent(title: null, blocks: chapterBlocks));
        chapterBlocks = [];
        chapterWordCount = 0;
      }
    }
    if (chapterBlocks.isNotEmpty) {
      chapters.add(DocxChapterContent(title: null, blocks: chapterBlocks));
    }
    return chapters;
  }
}
