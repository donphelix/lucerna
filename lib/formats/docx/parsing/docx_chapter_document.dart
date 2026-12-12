import 'package:xml/xml.dart';

import 'package:lucerna/formats/docx/models/docx_block.dart';
import 'package:lucerna/formats/docx/models/docx_chapter_content.dart';
import 'package:lucerna/formats/docx/models/docx_list_item.dart';

abstract final class DocxChapterDocument {
  static const _xhtmlNamespace = 'http://www.w3.org/1999/xhtml';
  static const _notesClass = 'notes';

  static String render(DocxChapterContent chapter, List<XmlElement> notes) =>
      XmlDocument([
        XmlDeclaration([
          XmlAttribute(XmlName.parts('version'), '1.0'),
          XmlAttribute(XmlName.parts('encoding'), 'utf-8'),
        ]),
        XmlDoctype('html'),
        XmlElement(
          XmlName.parts('html'),
          [XmlAttribute(XmlName.parts('xmlns'), _xhtmlNamespace)],
          [
            XmlElement(XmlName.parts('head'), const [], [
              XmlElement(XmlName.parts('title'), const [], [
                XmlText(chapter.title ?? ''),
              ]),
            ]),
            XmlElement(XmlName.parts('body'), const [], [
              ..._withListsGrouped(chapter.blocks),
              if (notes.isNotEmpty) ...[
                XmlElement(XmlName.parts('hr')),
                XmlElement(XmlName.parts('section'), [
                  XmlAttribute(XmlName.parts('class'), _notesClass),
                ], notes),
              ],
            ]),
          ],
        ),
      ]).toXmlString();

  static List<XmlNode> _withListsGrouped(List<DocxBlock> blocks) {
    final List<XmlNode> bodyNodes = [];
    final List<_OpenList> openLists = [];
    for (final DocxBlock block in blocks) {
      final DocxListItem? listItem = block.listItem;
      if (listItem == null) {
        openLists.clear();
        bodyNodes.add(block.element);
        continue;
      }
      while (openLists.isNotEmpty && openLists.last.level > listItem.level) {
        openLists.removeLast();
      }
      if (openLists.isNotEmpty &&
          openLists.last.level == listItem.level &&
          !openLists.last.item.belongsToSameListAs(listItem)) {
        openLists.removeLast();
      }
      if (openLists.isEmpty || openLists.last.level < listItem.level) {
        final XmlElement list = XmlElement(
          XmlName.parts(listItem.isOrdered ? 'ol' : 'ul'),
        );
        if (openLists.isEmpty) {
          bodyNodes.add(list);
        } else {
          openLists.last.list.lastElementChild!.children.add(list);
        }
        openLists.add(_OpenList(list, listItem));
      }
      openLists.last.list.children.add(block.element);
    }
    return bodyNodes;
  }
}

class _OpenList {
  const _OpenList(this.list, this.item);

  final XmlElement list;
  final DocxListItem item;

  int get level => item.level;
}
