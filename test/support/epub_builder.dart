import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

enum EpubVersion { two, three }

class EpubBuilder {
  const EpubBuilder({
    this.version = EpubVersion.three,
    this.packageDirectory = 'OEBPS',
    this.title = 'Walden',
    this.author = 'Henry David Thoreau',
    this.chapterFileNames = const ['chapter one.xhtml', 'chapter-two.xhtml'],
    this.hasCover = true,
    this.hasTableOfContents = true,
    this.hasBrokenTableOfContents = false,
    this.extraEntries = const {},
  });

  static const coverBytes = [0x89, 0x50, 0x4E, 0x47];
  static const _coverFileName = 'images/cover.png';
  static const _navigationFileName = 'nav.xhtml';
  static const _ncxFileName = 'toc.ncx';
  static const _packageFileName = 'content.opf';

  final EpubVersion version;
  final String packageDirectory;
  final String? title;
  final String? author;
  final List<String> chapterFileNames;
  final bool hasCover;
  final bool hasTableOfContents;
  final bool hasBrokenTableOfContents;
  final Map<String, String> extraEntries;

  String get packagePath => _inPackage(_packageFileName);

  static String chapterTitle(int chapterIndex) => 'Chapter ${chapterIndex + 1}';

  Uint8List build() {
    final mimeType = utf8.encode('application/epub+zip');
    final archive = Archive()
      ..addFile(ArchiveFile.noCompress('mimetype', mimeType.length, mimeType))
      ..addFile(ArchiveFile.string('META-INF/container.xml', _container()))
      ..addFile(ArchiveFile.string(packagePath, _packageDocument()));
    for (final (chapterIndex, chapterFileName) in chapterFileNames.indexed) {
      archive.addFile(
        ArchiveFile.string(
          _inPackage(chapterFileName),
          _chapter(chapterTitle(chapterIndex)),
        ),
      );
    }
    if (hasCover) {
      archive.addFile(
        ArchiveFile.bytes(_inPackage(_coverFileName), coverBytes),
      );
    }
    if (hasTableOfContents) {
      final (fileName, content) = switch (version) {
        EpubVersion.three => (_navigationFileName, _navigationDocument()),
        EpubVersion.two => (_ncxFileName, _ncxDocument()),
      };
      archive.addFile(
        ArchiveFile.string(
          _inPackage(fileName),
          hasBrokenTableOfContents ? '<nav><a href=' : content,
        ),
      );
    }
    for (final MapEntry(key: entryName, value: content)
        in extraEntries.entries) {
      archive.addFile(ArchiveFile.string(entryName, content));
    }
    return ZipEncoder().encodeBytes(archive);
  }

  String _inPackage(String fileName) =>
      packageDirectory.isEmpty ? fileName : '$packageDirectory/$fileName';

  static String _href(String fileName) => Uri(path: fileName).toString();

  String _container() =>
      '''<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles>
    <rootfile full-path="$packagePath" media-type="application/oebps-package+xml"/>
  </rootfiles>
</container>''';

  String _packageDocument() {
    final isVersionThree = version == EpubVersion.three;
    final manifestItems = [
      for (final (chapterIndex, chapterFileName) in chapterFileNames.indexed)
        '<item id="chapter$chapterIndex" href="${_href(chapterFileName)}" '
            'media-type="application/xhtml+xml"/>',
      if (hasCover)
        '<item id="cover-image" href="$_coverFileName" media-type="image/png"'
            '${isVersionThree ? ' properties="cover-image"' : ''}/>',
      if (hasTableOfContents && isVersionThree)
        '<item id="nav" href="$_navigationFileName" '
            'media-type="application/xhtml+xml" properties="nav"/>',
      if (hasTableOfContents && !isVersionThree)
        '<item id="ncx" href="$_ncxFileName" '
            'media-type="application/x-dtbncx+xml"/>',
    ];
    final spineItems = [
      for (
        int chapterIndex = 0;
        chapterIndex < chapterFileNames.length;
        chapterIndex++
      )
        '<itemref idref="chapter$chapterIndex"/>',
    ];
    final spineTableOfContents = hasTableOfContents && !isVersionThree
        ? ' toc="ncx"'
        : '';
    return '''<?xml version="1.0"?>
<package xmlns="http://www.idpf.org/2007/opf" version="${isVersionThree ? '3.0' : '2.0'}">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    ${title == null ? '' : '<dc:title>$title</dc:title>'}
    ${author == null ? '' : '<dc:creator>$author</dc:creator>'}
    ${hasCover && !isVersionThree ? '<meta name="cover" content="cover-image"/>' : ''}
  </metadata>
  <manifest>${manifestItems.join()}</manifest>
  <spine$spineTableOfContents>${spineItems.join()}</spine>
</package>''';
  }

  static String _chapter(String heading) =>
      '<html xmlns="http://www.w3.org/1999/xhtml"><head><title>$heading</title>'
      '</head><body><h1>$heading</h1><p>Some text.</p></body></html>';

  String _navigationDocument() {
    final links = [
      for (final (chapterIndex, chapterFileName) in chapterFileNames.indexed)
        '<li><a href="${_href(chapterFileName)}#start">'
            '${chapterTitle(chapterIndex)}</a></li>',
    ];
    return '<html xmlns="http://www.w3.org/1999/xhtml" '
        'xmlns:epub="http://www.idpf.org/2007/ops"><body>'
        '<nav epub:type="landmarks"><ol><li><a href="nav.xhtml">Start</a></li></ol></nav>'
        '<nav epub:type="toc"><ol>${links.join()}</ol></nav></body></html>';
  }

  String _ncxDocument() {
    final navigationPoints = [
      for (final (chapterIndex, chapterFileName) in chapterFileNames.indexed)
        '<navPoint id="point$chapterIndex"><navLabel><text>'
            '${chapterTitle(chapterIndex)}</text></navLabel>'
            '<content src="${_href(chapterFileName)}"/></navPoint>',
    ];
    return '<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/"><navMap>'
        '${navigationPoints.join()}</navMap></ncx>';
  }
}
