import 'package:lucerna/formats/docx/models/docx_block.dart';
import 'package:lucerna/formats/docx/models/docx_note_reference.dart';

class DocxChapterContent {
  const DocxChapterContent({required this.title, required this.blocks});

  final String? title;
  final List<DocxBlock> blocks;

  List<DocxNoteReference> get noteReferences => [
    for (final DocxBlock block in blocks) ...block.noteReferences,
  ];
}
