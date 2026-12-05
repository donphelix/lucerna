import 'package:xml/xml.dart';

import 'package:lucerna/formats/epub/parsing/epub_content.dart';
import 'package:lucerna/formats/epub/parsing/epub_package_document.dart';
import 'package:lucerna/formats/models/table_of_contents_entry.dart';

class EpubTableOfContentsReader {
  const EpubTableOfContentsReader(this._content);

  static const _tableOfContentsNavigationType = 'toc';

  final EpubContent _content;

  Future<List<TableOfContentsEntry>> readOrEmptyWhenBroken(
    EpubPackageDocument package,
    List<String> chapterPaths,
  ) async {
    try {
      return await _read(package, chapterPaths);
    } on Exception {
      return const [];
    }
  }

  Future<List<TableOfContentsEntry>> _read(
    EpubPackageDocument package,
    List<String> chapterPaths,
  ) async {
    final navigationDocumentPath = package.navigationDocumentPath;
    final ncxPath = package.ncxPath;
    final List<({String title, String href})> links;
    final String tableOfContentsPath;
    if (navigationDocumentPath != null) {
      tableOfContentsPath = navigationDocumentPath;
      links = _navigationLinks(await _content.readXml(navigationDocumentPath));
    } else if (ncxPath != null) {
      tableOfContentsPath = ncxPath;
      links = _ncxLinks(await _content.readXml(ncxPath));
    } else {
      return const [];
    }

    final chapterIndexByPath = {
      for (final (chapterIndex, chapterPath) in chapterPaths.indexed)
        chapterPath: chapterIndex,
    };
    final tableOfContentsDirectory = EpubContent.directoryOf(
      tableOfContentsPath,
    );
    return [
      for (final link in links)
        if (chapterIndexByPath[EpubContent.resolve(
              tableOfContentsDirectory,
              link.href,
            )]
            case final chapterIndex?)
          TableOfContentsEntry(
            title: link.title.trim(),
            chapterIndex: chapterIndex,
          ),
    ];
  }

  List<({String title, String href})> _navigationLinks(
    XmlDocument navigationDocument,
  ) {
    final navigationElements = EpubContent.elementsNamed(
      navigationDocument,
      'nav',
    );
    final tableOfContentsNavigation =
        navigationElements.where(_isTableOfContentsNavigation).firstOrNull ??
        navigationElements.first;
    return [
      for (final anchor in EpubContent.elementsNamed(
        tableOfContentsNavigation,
        'a',
      ))
        (title: anchor.innerText, href: anchor.getAttribute('href') ?? ''),
    ];
  }

  bool _isTableOfContentsNavigation(XmlElement navigation) =>
      navigation.attributes.any(
        (attribute) =>
            attribute.name.local == 'type' &&
            attribute.value.contains(_tableOfContentsNavigationType),
      );

  List<({String title, String href})> _ncxLinks(XmlDocument ncxDocument) => [
    for (final navigationPoint in EpubContent.elementsNamed(
      ncxDocument,
      'navPoint',
    ))
      (
        title: EpubContent.elementsNamed(
          navigationPoint,
          'text',
        ).first.innerText,
        href:
            EpubContent.elementsNamed(
              navigationPoint,
              'content',
            ).first.getAttribute('src') ??
            '',
      ),
  ];
}
