import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:xml/xml.dart';

import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/formats/epub/parsing/epub_content.dart';

class EpubSvgCover {
  const EpubSvgCover(this._content);

  static const svgExtension = '.svg';
  static const extractedCoverName = 'cover';
  static const _imageElementName = 'image';
  static const _linkAttributeName = 'href';
  static const _dataUriPattern = r'^data:image/(\w+);base64,(.*)$';
  static const _jpegSubtype = 'jpeg';
  static const _jpegExtension = 'jpg';

  final EpubContent _content;

  static bool isSvg(String contentPath) =>
      path.extension(contentPath).toLowerCase() == svgExtension;

  Future<String?> rasterCoverPath(
    String svgContentPath,
    BookFiles bookFiles,
  ) async {
    final XmlDocument svgDocument;
    try {
      svgDocument = await _content.readXml(svgContentPath);
    } on XmlException {
      return null;
    }
    final imageLink = _firstImageLink(svgDocument);
    if (imageLink == null) {
      return null;
    }
    final embeddedImage = RegExp(
      _dataUriPattern,
      dotAll: true,
    ).firstMatch(imageLink.trim());
    if (embeddedImage != null) {
      return _saveEmbeddedImage(
        imageSubtype: embeddedImage.group(1)!,
        base64Data: embeddedImage.group(2)!,
        bookFiles: bookFiles,
      );
    }
    return _linkedImagePath(svgContentPath, imageLink);
  }

  static String? _firstImageLink(XmlDocument svgDocument) {
    final imageElement = EpubContent.elementsNamed(
      svgDocument,
      _imageElementName,
    ).firstOrNull;
    return imageElement?.attributes
        .where((attribute) => attribute.name.local == _linkAttributeName)
        .firstOrNull
        ?.value;
  }

  static Future<String?> _saveEmbeddedImage({
    required String imageSubtype,
    required String base64Data,
    required BookFiles bookFiles,
  }) async {
    final Uint8List imageBytes;
    try {
      imageBytes = base64.decode(base64.normalize(base64Data.trim()));
    } on FormatException {
      return null;
    }
    final fileExtension = imageSubtype == _jpegSubtype
        ? _jpegExtension
        : imageSubtype;
    final String coverPath = '$extractedCoverName.$fileExtension';
    await bookFiles.write(coverPath, imageBytes);
    return coverPath;
  }

  Future<String?> _linkedImagePath(
    String svgContentPath,
    String imageLink,
  ) async {
    final String imageContentPath = EpubContent.resolve(
      EpubContent.directoryOf(svgContentPath),
      imageLink,
    );
    try {
      if (!await _content.contains(imageContentPath)) {
        return null;
      }
      return EpubContent.bookPathOfLink(imageContentPath);
    } on FormatException {
      return null;
    }
  }
}
