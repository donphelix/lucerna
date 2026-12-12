import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

class DocxPackage {
  DocxPackage._(this._archive);

  static const documentPath = 'word/document.xml';
  static const contentTypesPath = '[Content_Types].xml';
  static const stylesPath = 'word/styles.xml';
  static const numberingPath = 'word/numbering.xml';
  static const footnotesPath = 'word/footnotes.xml';
  static const endnotesPath = 'word/endnotes.xml';
  static const corePropertiesPath = 'docProps/core.xml';

  final Archive _archive;

  static DocxPackage open(Uint8List fileBytes) {
    try {
      return DocxPackage._(ZipDecoder().decodeBytes(fileBytes));
    } on Object catch (decodingFailure) {
      throw FormatException(
        'This is not a readable Word document: $decodingFailure',
      );
    }
  }

  bool contains(String partPath) => _archive.findFile(partPath) != null;

  Uint8List? bytesAt(String partPath) => _archive.findFile(partPath)?.content;

  XmlDocument? xmlAt(String partPath) {
    final Uint8List? partBytes = bytesAt(partPath);
    if (partBytes == null) {
      return null;
    }
    try {
      return XmlDocument.parse(utf8.decode(partBytes, allowMalformed: true));
    } on XmlException {
      return null;
    }
  }

  XmlDocument get document {
    final XmlDocument? document = xmlAt(documentPath);
    if (document == null) {
      throw const FormatException('This Word document has no readable body.');
    }
    return document;
  }
}
