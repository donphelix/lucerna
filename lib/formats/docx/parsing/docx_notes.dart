import 'package:xml/xml.dart';

import 'package:lucerna/formats/docx/models/docx_note_kind.dart';
import 'package:lucerna/formats/docx/models/docx_note_reference.dart';
import 'package:lucerna/formats/docx/parsing/docx_package.dart';
import 'package:lucerna/formats/docx/parsing/docx_relationships.dart';
import 'package:lucerna/formats/docx/parsing/docx_xml.dart';

class DocxNotes {
  const DocxNotes._(this._notesByKind, this._relationshipsByKind);

  final Map<DocxNoteKind, Map<String, XmlElement>> _notesByKind;
  final Map<DocxNoteKind, DocxRelationships> _relationshipsByKind;

  static DocxNotes read(DocxPackage package) => DocxNotes._(
    {
      for (final DocxNoteKind kind in DocxNoteKind.values)
        kind: _notesIn(package.xmlAt(kind.partPath), kind),
    },
    {
      for (final DocxNoteKind kind in DocxNoteKind.values)
        kind: DocxRelationships.of(package, kind.partPath),
    },
  );

  XmlElement? noteFor(DocxNoteReference reference) =>
      _notesByKind[reference.kind]?[reference.noteId];

  DocxRelationships relationshipsFor(DocxNoteReference reference) =>
      _relationshipsByKind[reference.kind]!;

  static Map<String, XmlElement> _notesIn(
    XmlDocument? notesDocument,
    DocxNoteKind kind,
  ) {
    if (notesDocument == null) {
      return const {};
    }
    return {
      for (final XmlElement note in DocxXml.descendantsNamed(
        notesDocument,
        kind.elementName,
      ))
        if (DocxXml.attribute(note, 'type') == null)
          if (DocxXml.attribute(note, 'id') case final String noteId)
            noteId: note,
    };
  }
}
