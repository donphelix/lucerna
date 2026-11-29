import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:xml/xml.dart';

class EpubContent {
  const EpubContent(this.directory);

  static const _fragmentSeparator = '#';

  final Directory directory;

  File fileAt(String contentPath) {
    final filePath = path.normalize(
      path.join(directory.path, Uri.decodeFull(contentPath)),
    );
    if (!path.isWithin(directory.path, filePath)) {
      throw FormatException('This EPUB points outside itself: $contentPath');
    }
    return File(filePath);
  }

  Future<XmlDocument> readXml(String contentPath) async {
    final fileBytes = await fileAt(contentPath).readAsBytes();
    return XmlDocument.parse(utf8.decode(fileBytes, allowMalformed: true));
  }

  static String resolve(String baseContentPath, String href) => path.posix
      .normalize(path.posix.join(baseContentPath, withoutFragment(href)));

  static String directoryOf(String contentPath) =>
      path.posix.dirname(contentPath);

  static String withoutFragment(String href) =>
      href.split(_fragmentSeparator).first;

  static Iterable<XmlElement> elementsNamed(XmlNode node, String localName) =>
      node.descendantElements.where(
        (element) => element.name.local == localName,
      );
}
