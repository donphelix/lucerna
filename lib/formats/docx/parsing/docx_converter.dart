import 'dart:typed_data';

import 'package:xml/xml.dart';

import 'package:lucerna/formats/docx/models/docx_block.dart';
import 'package:lucerna/formats/docx/models/docx_chapter.dart';
import 'package:lucerna/formats/docx/models/docx_chapter_content.dart';
import 'package:lucerna/formats/docx/models/docx_conversion.dart';
import 'package:lucerna/formats/docx/models/docx_note_reference.dart';
import 'package:lucerna/formats/docx/parsing/docx_chapter_document.dart';
import 'package:lucerna/formats/docx/parsing/docx_chapter_splitter.dart';
import 'package:lucerna/formats/docx/parsing/docx_html_writer.dart';
import 'package:lucerna/formats/docx/parsing/docx_metadata_reader.dart';
import 'package:lucerna/formats/docx/parsing/docx_notes.dart';
import 'package:lucerna/formats/docx/parsing/docx_numbering.dart';
import 'package:lucerna/formats/docx/parsing/docx_package.dart';
import 'package:lucerna/formats/docx/parsing/docx_relationships.dart';
import 'package:lucerna/formats/docx/parsing/docx_styles.dart';
import 'package:lucerna/formats/docx/parsing/docx_xml.dart';

abstract final class DocxConverter {
  static DocxConversion convert(Uint8List fileBytes) {
    final DocxPackage package = DocxPackage.open(fileBytes);
    final XmlElement? body = DocxXml.descendantsNamed(
      package.document,
      'body',
    ).firstOrNull;
    if (body == null) {
      throw const FormatException('This Word document has no body.');
    }
    final DocxHtmlWriter writer = DocxHtmlWriter(
      package,
      DocxStyles.read(package.xmlAt(DocxPackage.stylesPath)),
      DocxNumbering.read(package.xmlAt(DocxPackage.numberingPath)),
    );
    final List<DocxBlock> blocks = writer.blocksOf(
      body,
      DocxRelationships.of(package, DocxPackage.documentPath),
    );
    if (blocks.isEmpty) {
      throw const FormatException('This Word document has no text.');
    }
    final DocxNotes notes = DocxNotes.read(package);
    final List<DocxChapter> chapters = [
      for (final DocxChapterContent chapter in DocxChapterSplitter.split(
        blocks,
      ))
        DocxChapter(
          title: chapter.title,
          xhtml: DocxChapterDocument.render(
            chapter,
            _notesOf(chapter, notes, writer),
          ),
        ),
    ];
    final DocxMetadataReader metadata = DocxMetadataReader(package);
    return DocxConversion(
      title: metadata.title,
      author: metadata.author,
      chapters: chapters,
      mediaFiles: writer.mediaFiles,
      coverMediaPath: _coverOf(blocks),
    );
  }

  static List<XmlElement> _notesOf(
    DocxChapterContent chapter,
    DocxNotes notes,
    DocxHtmlWriter writer,
  ) => [
    for (final DocxNoteReference reference in chapter.noteReferences)
      if (notes.noteFor(reference) case final note?)
        ...writer.noteParagraphs(
          reference,
          note,
          notes.relationshipsFor(reference),
        ),
  ];

  static String? _coverOf(List<DocxBlock> blocks) {
    for (final DocxBlock block in blocks) {
      if (block.leadingImagePath != null || block.hasText) {
        return block.leadingImagePath;
      }
    }
    return null;
  }
}
