import 'package:xml/xml.dart';

import 'package:lucerna/formats/epub/parsing/epub_content.dart';

class EpubPackageDocument {
  EpubPackageDocument._(this._document, this._packageDirectory)
    : _itemsById = {
        for (final item in EpubContent.elementsNamed(_document, 'item'))
          ?item.getAttribute('id'): item,
      };

  static const _containerPath = 'META-INF/container.xml';
  static const _coverImageProperty = 'cover-image';
  static const _navigationProperty = 'nav';
  static const _propertySeparator = ' ';

  final XmlDocument _document;
  final String _packageDirectory;
  final Map<String, XmlElement> _itemsById;

  static Future<EpubPackageDocument> read(EpubContent content) async {
    if (!await content.fileAt(_containerPath).exists()) {
      throw const FormatException('This EPUB has no container.');
    }
    final container = await content.readXml(_containerPath);
    final packagePath = EpubContent.elementsNamed(container, 'rootfile')
        .map((rootFile) => rootFile.getAttribute('full-path'))
        .nonNulls
        .firstOrNull;
    if (packagePath == null) {
      throw const FormatException('This EPUB has no package document.');
    }
    return EpubPackageDocument._(
      await content.readXml(packagePath),
      EpubContent.directoryOf(packagePath),
    );
  }

  String? get title => _firstText('title');

  String? get author => _firstText('creator');

  List<String> get chapterPaths => [
    for (final itemReference in EpubContent.elementsNamed(_document, 'itemref'))
      if (_itemsById[itemReference.getAttribute('idref')] case final item?)
        ?_contentPathOf(item),
  ];

  String? get coverImagePath {
    final coverItem =
        _itemWithProperty(_coverImageProperty) ?? _itemNamedByCoverMeta();
    return coverItem == null ? null : _contentPathOf(coverItem);
  }

  String? get navigationDocumentPath {
    final navigationItem = _itemWithProperty(_navigationProperty);
    return navigationItem == null ? null : _contentPathOf(navigationItem);
  }

  String? get ncxPath {
    final spine = EpubContent.elementsNamed(_document, 'spine').firstOrNull;
    final ncxItem = _itemsById[spine?.getAttribute('toc')];
    return ncxItem == null ? null : _contentPathOf(ncxItem);
  }

  XmlElement? _itemWithProperty(String property) => _itemsById.values
      .where(
        (item) => (item.getAttribute('properties') ?? '')
            .split(_propertySeparator)
            .contains(property),
      )
      .firstOrNull;

  XmlElement? _itemNamedByCoverMeta() {
    final coverMeta = EpubContent.elementsNamed(
      _document,
      'meta',
    ).where((meta) => meta.getAttribute('name') == 'cover').firstOrNull;
    return _itemsById[coverMeta?.getAttribute('content')];
  }

  String? _contentPathOf(XmlElement item) {
    final href = item.getAttribute('href');
    return href == null ? null : EpubContent.resolve(_packageDirectory, href);
  }

  String? _firstText(String localName) {
    final text = EpubContent.elementsNamed(
      _document,
      localName,
    ).firstOrNull?.innerText.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
