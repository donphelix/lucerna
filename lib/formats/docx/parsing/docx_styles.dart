import 'package:xml/xml.dart';

import 'package:lucerna/formats/docx/models/docx_list_reference.dart';
import 'package:lucerna/formats/docx/models/docx_run_format.dart';
import 'package:lucerna/formats/docx/parsing/docx_list_reference_reader.dart';
import 'package:lucerna/formats/docx/parsing/docx_run_format_reader.dart';
import 'package:lucerna/formats/docx/parsing/docx_xml.dart';

class DocxStyles {
  const DocxStyles._(this._stylesById);

  static const empty = DocxStyles._({});

  static const deepestHeadingLevel = 6;
  static const _deepestBasedOnChain = 16;
  static const _titleStyleName = 'title';
  static final _headingStyleName = RegExp(r'^heading\s*([1-9])$');
  static final _headingStyleId = RegExp(r'^heading([1-9])$');
  static const _outlineLevelOfBodyText = 9;

  final Map<String, XmlElement> _stylesById;

  static DocxStyles read(XmlDocument? stylesDocument) {
    if (stylesDocument == null) {
      return empty;
    }
    return DocxStyles._({
      for (final XmlElement style in DocxXml.descendantsNamed(
        stylesDocument,
        'style',
      ))
        if (DocxXml.attribute(style, 'styleId') case final String styleId)
          styleId: style,
    });
  }

  int? headingLevelOf(String? styleId) {
    if (styleId == null) {
      return null;
    }
    if (!_stylesById.containsKey(styleId)) {
      return _levelFromMatch(_headingStyleId, styleId);
    }
    for (final XmlElement style in _chainOf(styleId)) {
      final int? levelFromName = _levelFromMatch(
        _headingStyleName,
        _nameOf(style),
      );
      if (levelFromName != null) {
        return levelFromName;
      }
      final int? levelFromOutline = outlineHeadingLevel(
        DocxXml.childNamed(style, 'pPr'),
      );
      if (levelFromOutline != null) {
        return levelFromOutline;
      }
    }
    return null;
  }

  bool isTitle(String? styleId) {
    if (styleId == null) {
      return false;
    }
    if (!_stylesById.containsKey(styleId)) {
      return styleId.toLowerCase() == _titleStyleName;
    }
    return _chainOf(styleId).any((style) => _nameOf(style) == _titleStyleName);
  }

  DocxListReference? listOf(String? styleId) {
    if (styleId == null) {
      return null;
    }
    for (final XmlElement style in _chainOf(styleId)) {
      final DocxListReference? listReference = DocxListReferenceReader.read(
        DocxXml.childNamed(style, 'pPr'),
      );
      if (listReference != null) {
        return listReference;
      }
    }
    return null;
  }

  DocxRunFormat runFormatOf(String? styleId) {
    if (styleId == null) {
      return DocxRunFormat.plain;
    }
    DocxRunFormat runFormat = DocxRunFormat.plain;
    for (final XmlElement style in _chainOf(styleId).toList().reversed) {
      runFormat = DocxRunFormatReader.read(
        DocxXml.childNamed(style, 'rPr'),
        inherited: runFormat,
      );
    }
    return runFormat;
  }

  static int? outlineHeadingLevel(XmlElement? paragraphProperties) {
    final int? outlineLevel = int.tryParse(
      DocxXml.childValue(paragraphProperties, 'outlineLvl') ?? '',
    );
    if (outlineLevel == null || outlineLevel >= _outlineLevelOfBodyText) {
      return null;
    }
    return _cappedHeadingLevel(outlineLevel + 1);
  }

  Iterable<XmlElement> _chainOf(String styleId) sync* {
    String? currentStyleId = styleId;
    for (
      int depth = 0;
      depth < _deepestBasedOnChain && currentStyleId != null;
      depth++
    ) {
      final XmlElement? style = _stylesById[currentStyleId];
      if (style == null) {
        return;
      }
      yield style;
      currentStyleId = DocxXml.childValue(style, 'basedOn');
    }
  }

  static String _nameOf(XmlElement style) =>
      (DocxXml.childValue(style, 'name') ?? '').trim().toLowerCase();

  static int? _levelFromMatch(RegExp pattern, String text) {
    final RegExpMatch? match = pattern.firstMatch(text.toLowerCase());
    if (match == null) {
      return null;
    }
    return _cappedHeadingLevel(int.parse(match.group(1)!));
  }

  static int _cappedHeadingLevel(int level) =>
      level > deepestHeadingLevel ? deepestHeadingLevel : level;
}
