import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:xml/xml.dart';

import 'package:lucerna/core/books/models/book_files.dart';

class EpubContent {
  const EpubContent(this._bookFiles);

  static const folderName = 'content';
  static const _fragmentSeparator = '#';

  final BookFiles _bookFiles;

  static String bookPathOfLink(String contentPath) {
    final String? bookPath = bookPathOfEntry(Uri.decodeFull(contentPath));
    if (bookPath == null) {
      throw FormatException('This EPUB points outside itself: $contentPath');
    }
    return bookPath;
  }

  static String? bookPathOfEntry(String entryName) {
    final String bookPath = path.posix.normalize(
      path.posix.join(folderName, entryName),
    );
    return path.posix.isWithin(folderName, bookPath) ? bookPath : null;
  }

  Future<Uint8List?> read(String contentPath) =>
      _bookFiles.read(bookPathOfLink(contentPath));

  Future<bool> contains(String contentPath) async =>
      await read(contentPath) != null;

  Future<XmlDocument> readXml(String contentPath) async {
    final Uint8List? fileBytes = await read(contentPath);
    if (fileBytes == null) {
      throw FormatException('This EPUB is missing $contentPath');
    }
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
