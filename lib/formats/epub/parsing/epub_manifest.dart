import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;

import 'package:lucerna/formats/models/table_of_contents_entry.dart';

class EpubManifest {
  const EpubManifest({
    required this.chapterPaths,
    required this.chapterSizes,
    required this.tableOfContents,
  });

  static const fileName = 'manifest.json';
  static const contentFolderName = 'content';

  static const _chapterPathsKey = 'chapterPaths';
  static const _chapterSizesKey = 'chapterSizes';
  static const _tableOfContentsKey = 'tableOfContents';
  static const _titleKey = 'title';
  static const _chapterIndexKey = 'chapterIndex';

  final List<String> chapterPaths;
  final List<int> chapterSizes;
  final List<TableOfContentsEntry> tableOfContents;

  int get lastChapterIndex => chapterPaths.length - 1;

  double bookProgressionAt(int chapterIndex, double chapterProgression) {
    final totalSize = _sumOf(chapterSizes);
    final sizeBeforeChapter = _sumOf(chapterSizes.take(chapterIndex));
    final readSizeInChapter = chapterProgression * chapterSizes[chapterIndex];
    return (sizeBeforeChapter + readSizeInChapter) / totalSize;
  }

  static int _sumOf(Iterable<int> sizes) =>
      sizes.fold(0, (runningTotal, size) => runningTotal + size);

  static Future<EpubManifest> load(Directory bookDirectory) async {
    final json = jsonDecode(
      await _fileIn(bookDirectory).readAsString(),
    ) as Map<String, Object?>;
    final tableOfContentsJson = (json[_tableOfContentsKey] as List)
        .cast<Map<String, Object?>>();
    return EpubManifest(
      chapterPaths: (json[_chapterPathsKey] as List).cast<String>(),
      chapterSizes: (json[_chapterSizesKey] as List).cast<int>(),
      tableOfContents: [
        for (final entryJson in tableOfContentsJson)
          TableOfContentsEntry(
            title: entryJson[_titleKey] as String,
            chapterIndex: entryJson[_chapterIndexKey] as int,
          ),
      ],
    );
  }

  Future<void> save(Directory bookDirectory) =>
      _fileIn(bookDirectory).writeAsString(
        jsonEncode({
          _chapterPathsKey: chapterPaths,
          _chapterSizesKey: chapterSizes,
          _tableOfContentsKey: [
            for (final entry in tableOfContents)
              {_titleKey: entry.title, _chapterIndexKey: entry.chapterIndex},
          ],
        }),
      );

  static File _fileIn(Directory bookDirectory) =>
      File(path.join(bookDirectory.path, fileName));
}
