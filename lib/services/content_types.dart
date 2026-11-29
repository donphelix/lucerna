import 'dart:io';

import 'package:path/path.dart' as path;

abstract final class ContentTypes {
  static const _utf8 = 'utf-8';
  static const _xhtmlExtension = '.xhtml';
  static const _chapterExtensions = {_xhtmlExtension, '.html', '.htm'};

  static final html = ContentType('text', 'html', charset: _utf8);
  static final _unknown = ContentType('application', 'octet-stream');

  static final _byExtension = {
    _xhtmlExtension: ContentType('application', 'xhtml+xml', charset: _utf8),
    '.html': html,
    '.htm': html,
    '.css': ContentType('text', 'css', charset: _utf8),
    '.js': ContentType('text', 'javascript', charset: _utf8),
    '.svg': ContentType('image', 'svg+xml', charset: _utf8),
    '.jpg': ContentType('image', 'jpeg'),
    '.jpeg': ContentType('image', 'jpeg'),
    '.png': ContentType('image', 'png'),
    '.gif': ContentType('image', 'gif'),
    '.webp': ContentType('image', 'webp'),
    '.ttf': ContentType('font', 'ttf'),
    '.otf': ContentType('font', 'otf'),
    '.woff': ContentType('font', 'woff'),
    '.woff2': ContentType('font', 'woff2'),
  };

  static ContentType forPath(String filePath) =>
      _byExtension[_extensionOf(filePath)] ?? _unknown;

  static bool isChapter(String filePath) =>
      _chapterExtensions.contains(_extensionOf(filePath));

  static bool isXhtml(String filePath) =>
      _extensionOf(filePath) == _xhtmlExtension;

  static String _extensionOf(String filePath) =>
      path.extension(filePath).toLowerCase();
}
