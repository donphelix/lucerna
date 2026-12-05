import 'dart:io';

import 'package:xml/xml.dart';

import 'package:lucerna/core/book_server/content_types.dart';

class ChapterDocument {
  const ChapterDocument({required this.filePath, required this.markup});

  static final _entityMissingFromPlainXml = RegExp(
    r'&(?!(?:amp|lt|gt|quot|apos);)[A-Za-z][A-Za-z0-9]*;',
  );
  static const _headClosingTag = '</head>';
  static const _bodyClosingTag = '</body>';
  static const _notFound = -1;

  final String filePath;
  final String markup;

  ContentType get contentType {
    if (!ContentTypes.isXhtml(filePath)) {
      return ContentTypes.forPath(filePath);
    }
    return _isWellFormedXml
        ? ContentTypes.forPath(filePath)
        : ContentTypes.html;
  }

  String withInjectedHeadMarkup(String headMarkup) {
    final insertionIndex = _headMarkupInsertionIndex;
    if (insertionIndex == _notFound) {
      return markup;
    }
    return markup.replaceRange(insertionIndex, insertionIndex, headMarkup);
  }

  bool get _isWellFormedXml {
    if (_entityMissingFromPlainXml.hasMatch(markup)) {
      return false;
    }
    try {
      XmlDocument.parse(markup);
      return true;
    } on XmlException {
      return false;
    }
  }

  int get _headMarkupInsertionIndex {
    final lowerCaseMarkup = markup.toLowerCase();
    final headClosingIndex = lowerCaseMarkup.lastIndexOf(_headClosingTag);
    if (headClosingIndex != _notFound) {
      return headClosingIndex;
    }
    return lowerCaseMarkup.lastIndexOf(_bodyClosingTag);
  }
}
