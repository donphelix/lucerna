import 'package:path/path.dart' as path;
import 'package:xml/xml.dart';

import 'package:lucerna/formats/docx/parsing/docx_package.dart';
import 'package:lucerna/formats/docx/parsing/docx_xml.dart';

class DocxRelationships {
  const DocxRelationships._(this._packagePaths, this._externalLinks);

  static const _relationshipsFolder = '_rels';
  static const _relationshipsExtension = '.rels';
  static const _externalTargetMode = 'External';
  static const _packageRoot = '/';

  final Map<String, String> _packagePaths;
  final Map<String, String> _externalLinks;

  static DocxRelationships of(DocxPackage package, String partPath) {
    final String partFolder = path.posix.dirname(partPath);
    final XmlDocument? relationshipsDocument = package.xmlAt(
      path.posix.join(
        partFolder,
        _relationshipsFolder,
        '${path.posix.basename(partPath)}$_relationshipsExtension',
      ),
    );
    final Map<String, String> packagePaths = {};
    final Map<String, String> externalLinks = {};
    final Iterable<XmlElement> relationships = relationshipsDocument == null
        ? const []
        : DocxXml.descendantsNamed(relationshipsDocument, 'Relationship');
    for (final XmlElement relationship in relationships) {
      final String? relationshipId = relationship.getAttribute('Id');
      final String? target = relationship.getAttribute('Target');
      if (relationshipId == null || target == null) {
        continue;
      }
      if (relationship.getAttribute('TargetMode') == _externalTargetMode) {
        externalLinks[relationshipId] = target;
      } else {
        packagePaths[relationshipId] = _packagePathOf(partFolder, target);
      }
    }
    return DocxRelationships._(packagePaths, externalLinks);
  }

  String? packagePathOf(String relationshipId) => _packagePaths[relationshipId];

  String? externalLinkOf(String relationshipId) =>
      _externalLinks[relationshipId];

  static String _packagePathOf(String partFolder, String target) {
    if (target.startsWith(_packageRoot)) {
      return path.posix.normalize(target.substring(_packageRoot.length));
    }
    return path.posix.normalize(
      path.posix.join(partFolder, Uri.decodeFull(target)),
    );
  }
}
