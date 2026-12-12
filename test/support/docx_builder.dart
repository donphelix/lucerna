import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

class DocxBuilder {
  const DocxBuilder({
    this.title = 'Field Notes',
    this.author = 'Ada Lovelace',
    this.body = const [],
    this.footnotes = const [],
    this.internalTargets = const {},
    this.externalLinks = const {},
    this.media = const {},
    this.hasStyles = true,
  });

  static const pngBytes = [0x89, 0x50, 0x4E, 0x47];
  static const _wordNamespace =
      'http://schemas.openxmlformats.org/wordprocessingml/2006/main';
  static const _relationshipNamespace =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  static const _drawingNamespace =
      'http://schemas.openxmlformats.org/drawingml/2006/main';
  static const _wordDrawingNamespace =
      'http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing';
  static const _packageRelationshipNamespace =
      'http://schemas.openxmlformats.org/package/2006/relationships';
  static const bulletListId = 1;
  static const numberedListId = 2;

  final String? title;
  final String? author;
  final List<String> body;
  final List<String> footnotes;
  final Map<String, String> internalTargets;
  final Map<String, String> externalLinks;
  final Map<String, List<int>> media;
  final bool hasStyles;

  static String paragraph(
    String text, {
    String? style,
    String runProperties = '',
    String paragraphProperties = '',
  }) =>
      '<w:p><w:pPr>${style == null ? '' : '<w:pStyle w:val="$style"/>'}'
      '$paragraphProperties</w:pPr>'
      '${run(text, runProperties: runProperties)}</w:p>';

  static String run(String text, {String runProperties = ''}) =>
      '<w:r><w:rPr>$runProperties</w:rPr>'
      '<w:t xml:space="preserve">${_escaped(text)}</w:t></w:r>';

  static String paragraphOfRuns(List<String> runs) =>
      '<w:p>${runs.join()}</w:p>';

  static String heading(int level, String text) =>
      paragraph(text, style: 'Heading$level');

  static String listItem(String text, {required int listId, int level = 0}) =>
      paragraph(
        text,
        paragraphProperties:
            '<w:numPr><w:ilvl w:val="$level"/>'
            '<w:numId w:val="$listId"/></w:numPr>',
      );

  static String image(String relationshipId, {String description = ''}) =>
      '<w:r><w:drawing><wp:inline><wp:docPr id="1" name="Picture" '
      'descr="$description"/><a:graphic><a:graphicData><pic:pic '
      'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">'
      '<pic:blipFill><a:blip r:embed="$relationshipId"/></pic:blipFill>'
      '</pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r>';

  static String footnoteReference(int footnoteId) =>
      '<w:r><w:footnoteReference w:id="$footnoteId"/></w:r>';

  static String hyperlink(String relationshipId, String text) =>
      '<w:hyperlink r:id="$relationshipId">${run(text)}</w:hyperlink>';

  static String table(List<List<String>> rows, {int spanOfFirstCell = 1}) {
    final StringBuffer table = StringBuffer('<w:tbl>');
    for (final (int rowIndex, List<String> row) in rows.indexed) {
      table.write('<w:tr>');
      for (final (int cellIndex, String cellText) in row.indexed) {
        final bool isSpanned =
            rowIndex == 0 && cellIndex == 0 && spanOfFirstCell > 1;
        table.write(
          '<w:tc><w:tcPr>'
          '${isSpanned ? '<w:gridSpan w:val="$spanOfFirstCell"/>' : ''}'
          '</w:tcPr>${paragraph(cellText)}</w:tc>',
        );
      }
      table.write('</w:tr>');
    }
    table.write('</w:tbl>');
    return table.toString();
  }

  static String wordsOf(int wordCount) => List<String>.generate(
    wordCount,
    (wordIndex) => 'word$wordIndex',
  ).join(' ');

  Uint8List build() {
    final Archive archive = Archive()
      ..addFile(ArchiveFile.string('[Content_Types].xml', _contentTypes()))
      ..addFile(ArchiveFile.string('word/document.xml', _document()))
      ..addFile(
        ArchiveFile.string('word/_rels/document.xml.rels', _relationships()),
      )
      ..addFile(ArchiveFile.string('word/numbering.xml', _numbering()));
    if (hasStyles) {
      archive.addFile(ArchiveFile.string('word/styles.xml', _styles()));
    }
    if (title != null || author != null) {
      archive.addFile(ArchiveFile.string('docProps/core.xml', _core()));
    }
    if (footnotes.isNotEmpty) {
      archive.addFile(ArchiveFile.string('word/footnotes.xml', _footnotes()));
    }
    for (final MapEntry(key: mediaPath, value: mediaBytes) in media.entries) {
      archive.addFile(ArchiveFile.bytes(mediaPath, mediaBytes));
    }
    return ZipEncoder().encodeBytes(archive);
  }

  static String _escaped(String text) =>
      const HtmlEscape(HtmlEscapeMode.element).convert(text);

  String _contentTypes() =>
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"/>';

  String _document() =>
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<w:document xmlns:w="$_wordNamespace" xmlns:r="$_relationshipNamespace" '
      'xmlns:a="$_drawingNamespace" xmlns:wp="$_wordDrawingNamespace">'
      '<w:body>${body.join()}<w:sectPr/></w:body></w:document>';

  String _relationships() {
    final StringBuffer relationships = StringBuffer(
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<Relationships xmlns="$_packageRelationshipNamespace">',
    );
    for (final MapEntry(key: relationshipId, value: target)
        in internalTargets.entries) {
      relationships.write(
        '<Relationship Id="$relationshipId" Type="image" Target="$target"/>',
      );
    }
    for (final MapEntry(key: relationshipId, value: link)
        in externalLinks.entries) {
      relationships.write(
        '<Relationship Id="$relationshipId" Type="hyperlink" '
        'Target="$link" TargetMode="External"/>',
      );
    }
    relationships.write('</Relationships>');
    return relationships.toString();
  }

  String _styles() =>
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<w:styles xmlns:w="$_wordNamespace">'
      '<w:style w:type="paragraph" w:styleId="Normal">'
      '<w:name w:val="Normal"/></w:style>'
      '<w:style w:type="paragraph" w:styleId="Heading1">'
      '<w:name w:val="heading 1"/><w:basedOn w:val="Normal"/></w:style>'
      '<w:style w:type="paragraph" w:styleId="Heading2">'
      '<w:name w:val="heading 2"/><w:basedOn w:val="Normal"/></w:style>'
      '<w:style w:type="paragraph" w:styleId="Title">'
      '<w:name w:val="Title"/><w:basedOn w:val="Normal"/></w:style>'
      '<w:style w:type="paragraph" w:styleId="PartHeading">'
      '<w:name w:val="Part Heading"/><w:basedOn w:val="Heading1"/></w:style>'
      '<w:style w:type="character" w:styleId="Strong">'
      '<w:name w:val="Strong"/><w:rPr><w:b/></w:rPr></w:style>'
      '</w:styles>';

  String _numbering() =>
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<w:numbering xmlns:w="$_wordNamespace">'
      '<w:abstractNum w:abstractNumId="10">'
      '<w:lvl w:ilvl="0"><w:numFmt w:val="bullet"/></w:lvl>'
      '<w:lvl w:ilvl="1"><w:numFmt w:val="bullet"/></w:lvl></w:abstractNum>'
      '<w:abstractNum w:abstractNumId="20">'
      '<w:lvl w:ilvl="0"><w:numFmt w:val="decimal"/></w:lvl></w:abstractNum>'
      '<w:num w:numId="$bulletListId"><w:abstractNumId w:val="10"/></w:num>'
      '<w:num w:numId="$numberedListId"><w:abstractNumId w:val="20"/></w:num>'
      '</w:numbering>';

  String _core() =>
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
      'xmlns:dc="http://purl.org/dc/elements/1.1/">'
      '${title == null ? '' : '<dc:title>$title</dc:title>'}'
      '${author == null ? '' : '<dc:creator>$author</dc:creator>'}'
      '</cp:coreProperties>';

  String _footnotes() {
    final StringBuffer notes = StringBuffer(
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<w:footnotes xmlns:w="$_wordNamespace">'
      '<w:footnote w:type="separator" w:id="-1"><w:p><w:r><w:separator/>'
      '</w:r></w:p></w:footnote>',
    );
    for (final (int noteIndex, String noteText) in footnotes.indexed) {
      notes.write(
        '<w:footnote w:id="${noteIndex + 1}"><w:p><w:r><w:footnoteRef/></w:r>'
        '${run(noteText)}</w:p></w:footnote>',
      );
    }
    notes.write('</w:footnotes>');
    return notes.toString();
  }
}
