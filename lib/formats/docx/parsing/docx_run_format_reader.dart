import 'package:xml/xml.dart';

import 'package:lucerna/formats/docx/models/docx_run_format.dart';
import 'package:lucerna/formats/docx/parsing/docx_xml.dart';

abstract final class DocxRunFormatReader {
  static const _superscriptAlignment = 'superscript';
  static const _subscriptAlignment = 'subscript';

  static DocxRunFormat read(
    XmlElement? runProperties, {
    DocxRunFormat inherited = DocxRunFormat.plain,
  }) {
    if (runProperties == null) {
      return inherited;
    }
    final String? verticalAlignment = DocxXml.childValue(
      runProperties,
      'vertAlign',
    );
    return DocxRunFormat(
      isBold: _toggle(runProperties, 'b') ?? inherited.isBold,
      isItalic: _toggle(runProperties, 'i') ?? inherited.isItalic,
      isUnderlined: _toggle(runProperties, 'u') ?? inherited.isUnderlined,
      isStruckThrough:
          _toggle(runProperties, 'strike') ??
          _toggle(runProperties, 'dstrike') ??
          inherited.isStruckThrough,
      isSuperscript: verticalAlignment == null
          ? inherited.isSuperscript
          : verticalAlignment == _superscriptAlignment,
      isSubscript: verticalAlignment == null
          ? inherited.isSubscript
          : verticalAlignment == _subscriptAlignment,
    );
  }

  static bool? _toggle(XmlElement runProperties, String localName) {
    final XmlElement? toggle = DocxXml.childNamed(runProperties, localName);
    return toggle == null ? null : DocxXml.isSwitchedOn(toggle);
  }
}
