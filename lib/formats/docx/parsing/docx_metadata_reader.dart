import 'package:xml/xml.dart';

import 'package:lucerna/formats/docx/parsing/docx_package.dart';
import 'package:lucerna/formats/docx/parsing/docx_xml.dart';

class DocxMetadataReader {
  DocxMetadataReader(DocxPackage package)
    : _coreProperties = package.xmlAt(DocxPackage.corePropertiesPath);

  final XmlDocument? _coreProperties;

  String? get title => _firstText('title');

  String? get author => _firstText('creator');

  String? _firstText(String localName) {
    final XmlDocument? coreProperties = _coreProperties;
    if (coreProperties == null) {
      return null;
    }
    final String? text = DocxXml.descendantsNamed(
      coreProperties,
      localName,
    ).firstOrNull?.innerText.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
