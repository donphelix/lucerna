import 'package:xml/xml.dart';

import 'package:lucerna/formats/docx/models/docx_list_reference.dart';
import 'package:lucerna/formats/docx/parsing/docx_xml.dart';

abstract final class DocxListReferenceReader {
  static const _topLevel = 0;

  static DocxListReference? read(XmlElement? paragraphProperties) {
    final XmlElement? numberingProperties = DocxXml.childNamed(
      paragraphProperties,
      'numPr',
    );
    final String? numberingId = DocxXml.childValue(
      numberingProperties,
      'numId',
    );
    if (numberingId == null) {
      return null;
    }
    return DocxListReference(
      numberingId: numberingId,
      level:
          int.tryParse(DocxXml.childValue(numberingProperties, 'ilvl') ?? '') ??
          _topLevel,
    );
  }
}
