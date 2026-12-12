import 'package:xml/xml.dart';

import 'package:lucerna/formats/docx/models/docx_list_reference.dart';
import 'package:lucerna/formats/docx/parsing/docx_xml.dart';

class DocxNumbering {
  const DocxNumbering._(this._formatsByNumberingId);

  static const empty = DocxNumbering._({});

  static const _unorderedFormats = {'bullet', 'none'};

  final Map<String, Map<int, String>> _formatsByNumberingId;

  static DocxNumbering read(XmlDocument? numberingDocument) {
    if (numberingDocument == null) {
      return empty;
    }
    final Map<String, Map<int, String>> formatsByAbstractId = {
      for (final XmlElement abstractNumbering in DocxXml.descendantsNamed(
        numberingDocument,
        'abstractNum',
      ))
        if (DocxXml.attribute(abstractNumbering, 'abstractNumId')
            case final String abstractId)
          abstractId: _levelFormatsOf(abstractNumbering),
    };
    return DocxNumbering._({
      for (final XmlElement numbering in DocxXml.descendantsNamed(
        numberingDocument,
        'num',
      ))
        if ((
              DocxXml.attribute(numbering, 'numId'),
              formatsByAbstractId[DocxXml.childValue(
                numbering,
                'abstractNumId',
              )],
            )
            case (final String numberingId, final Map<int, String> formats))
          numberingId: formats,
    });
  }

  bool isOrdered(DocxListReference listReference) {
    final String? format =
        _formatsByNumberingId[listReference.numberingId]?[listReference.level];
    return format != null && !_unorderedFormats.contains(format);
  }

  static Map<int, String> _levelFormatsOf(XmlElement abstractNumbering) => {
    for (final XmlElement level in DocxXml.childrenNamed(
      abstractNumbering,
      'lvl',
    ))
      if ((
            int.tryParse(DocxXml.attribute(level, 'ilvl') ?? ''),
            DocxXml.childValue(level, 'numFmt'),
          )
          case (final int levelIndex, final String format))
        levelIndex: format,
  };
}
