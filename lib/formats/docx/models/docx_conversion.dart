import 'dart:typed_data';

import 'package:lucerna/formats/docx/models/docx_chapter.dart';

class DocxConversion {
  const DocxConversion({
    required this.title,
    required this.author,
    required this.chapters,
    required this.mediaFiles,
    required this.coverMediaPath,
  });

  final String? title;
  final String? author;
  final List<DocxChapter> chapters;
  final Map<String, Uint8List> mediaFiles;
  final String? coverMediaPath;
}
