import 'package:lucerna/formats/docx/models/docx_note_kind.dart';

class DocxNoteReference {
  const DocxNoteReference({
    required this.kind,
    required this.noteId,
    required this.number,
  });

  final DocxNoteKind kind;
  final String noteId;
  final int number;
}
